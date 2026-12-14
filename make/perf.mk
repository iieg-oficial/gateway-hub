.PHONY: perf perf-base

K6_IMAGE := grafana/k6:2.4.0
K6_REPORTES := $(HOME)/IIEG/reportes/k6
K6_BASE_ESPEJO := https://portalito.iieg
K6_BASE_PRODUCCION := https://iieg.jalisco.gob.mx

##@ Pruebas de carga

perf: ## Prueba k6 (espejo: smoke o carga; produccion: solo smoke); deja reporte y compara con la anterior
	@$(LIB)
	banner 'PERF' 'k6'
	destino=$$(pick 'Destino' 'espejo' 'produccion')
	if [ "$$destino" = 'produccion' ]; then
		escenario=smoke
		base_url='$(K6_BASE_PRODUCCION)'
		tls_inseguro=0
	else
		escenario=$$(pick 'Escenario' 'smoke' 'carga')
		base_url='$(K6_BASE_ESPEJO)'
		tls_inseguro=1
	fi
	hora=$$(date +%-H)
	dia=$$(date +%u)
	if [ "$$escenario" = 'carga' ] && [ "$$dia" -le 5 ] && [ "$$hora" -ge 8 ] && [ "$$hora" -lt 19 ]; then
		confirm 'Horario de trabajo: la carga frena al personal que prueba en el espejo.' 'carga'
	fi
	if [ "$$escenario" = 'carga' ]; then
		row 'Previo' 'una pasada por cada ruta' "$$C_DIM"
		docker run --rm --network=host \
			-e BASE_URL="$$base_url" -e TLS_INSEGURO="$$tls_inseguro" \
			-v "$$PWD/k6:/k6:ro" $(K6_IMAGE) run --quiet --vus 1 --iterations 1 /k6/smoke.js \
			> /dev/null 2>&1 \
			|| fail "Previo: alguna ruta de $$base_url no responde 200" 'El espejo no esta listo (reinicio, GeoServer en frio): la carga mediria la falla. Revisa con make perf, escenario smoke.'
		row 'Previo' 'ok'
	fi
	anterior=$$(ls -d "$(K6_REPORTES)"/*-"$$destino-$$escenario" 2>/dev/null | tail -1 || true)
	reporte="$(K6_REPORTES)/$$(date +%F-%H%M)-$$destino-$$escenario"
	mkdir -p "$$reporte"
	row 'Escenario' "$$escenario"
	row 'Destino' "$$base_url"
	row 'Reporte' "$$reporte" "$$C_DIM"
	rule
	git rev-parse --short HEAD > "$$reporte/commit.txt"
	rc=0
	docker run --rm --network=host --user "$$(id -u):$$(id -g)" \
		-e BASE_URL="$$base_url" -e TLS_INSEGURO="$$tls_inseguro" \
		-v "$$PWD/k6:/k6:ro" -v "$$reporte:/out" \
		$(K6_IMAGE) run --summary-export=/out/summary.json "/k6/$$escenario.js" \
		| tee "$$reporte/salida.txt" || rc=$$?
	rule
	if [ -s "$$reporte/summary.json" ]; then
		k6/comparar.sh "$$reporte" > "$$reporte/fila.md"
		if [ -n "$$anterior" ]; then
			row 'Contra' "$$(basename "$$anterior")" "$$C_DIM"
			k6/comparar.sh "$$reporte" "$$anterior" | tee "$$reporte/comparacion.txt" | sed 's/^/  /'
			rule
		fi
	fi
	if [ "$$rc" -eq 0 ]; then
		row 'Resultado' 'umbrales ok' "$$C_GREEN" "fila para la bitacora en $$reporte/fila.md"
	else
		row 'Resultado' 'umbrales rotos' "$$C_RED" "k6 salio con $$rc"
	fi
	printf '\n'
	exit "$$rc"

perf-base: ## Tomar una corrida de carga como linea base (k6/baseline.json), con selector
	@$(LIB)
	banner 'PERF BASE' 'linea base de la carga'
	mapfile -t corridas < <(ls -d "$(K6_REPORTES)"/*-espejo-carga 2>/dev/null | xargs -rn1 basename | sort -r)
	[ $${#corridas[@]} -gt 0 ] || fail 'Sin corridas: no hay reportes de carga en $(K6_REPORTES)' 'Corre make perf con el escenario carga.'
	elegida=$$(pick 'Corrida' "$${corridas[@]}")
	if [ -s k6/baseline.json ]; then
		row 'Antes' "$$(jq -r .corrida k6/baseline.json)" "$$C_DIM"
	fi
	k6/baseline.sh "$(K6_REPORTES)/$$elegida" > /dev/null
	row 'Ahora' "$$elegida"
	rule
	jq -r '.rutas | to_entries[] | "  \(.key)\t\(.value.p95) ms"' k6/baseline.json | column -t
	rule
	row 'Siguiente' 'commit de k6/baseline.json' "$$C_YELLOW"
	printf '\n'

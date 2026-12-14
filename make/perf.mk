.PHONY: perf

K6_IMAGE := grafana/k6:2.4.0
K6_REPORTES := $(HOME)/IIEG/reportes/k6
K6_BASE_ESPEJO := https://portalito.iieg

##@ Pruebas de carga

perf: ## Prueba k6 contra el espejo (smoke o carga); deja reporte y compara con la anterior
	@$(LIB)
	banner 'PERF' 'k6 contra el espejo'
	escenario=$$(pick 'Escenario' 'smoke' 'carga')
	hora=$$(date +%-H)
	dia=$$(date +%u)
	if [ "$$escenario" = 'carga' ] && [ "$$dia" -le 5 ] && [ "$$hora" -ge 8 ] && [ "$$hora" -lt 19 ]; then
		confirm 'Horario de trabajo: la carga frena al personal que prueba en el espejo.' 'carga'
	fi
	anterior=$$(ls -d "$(K6_REPORTES)"/*-espejo-"$$escenario" 2>/dev/null | tail -1 || true)
	reporte="$(K6_REPORTES)/$$(date +%F-%H%M)-espejo-$$escenario"
	mkdir -p "$$reporte"
	row 'Escenario' "$$escenario"
	row 'Destino' '$(K6_BASE_ESPEJO)'
	row 'Reporte' "$$reporte" "$$C_DIM"
	rule
	git rev-parse --short HEAD > "$$reporte/commit.txt"
	rc=0
	docker run --rm --network=host --user "$$(id -u):$$(id -g)" \
		-e BASE_URL='$(K6_BASE_ESPEJO)' \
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

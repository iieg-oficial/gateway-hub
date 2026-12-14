.PHONY: perf

K6_IMAGE := grafana/k6:2.4.0
K6_REPORTES := $(HOME)/IIEG/reportes/k6
K6_BASE_ESPEJO := https://portalito.iieg

##@ Pruebas de carga

perf: ## Prueba k6 contra el espejo, con selector de escenario; deja reporte en ~/IIEG/reportes/k6
	@$(LIB)
	banner 'PERF' 'k6 contra el espejo'
	escenario=$$(pick 'Escenario' 'smoke')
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
	if [ "$$rc" -eq 0 ]; then
		row 'Resultado' 'umbrales ok'
	else
		row 'Resultado' 'umbrales rotos' "$$C_RED" "k6 salio con $$rc"
	fi
	printf '\n'
	exit "$$rc"

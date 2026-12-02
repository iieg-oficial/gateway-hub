.PHONY: uso-plugin

uso-plugin: ## Uso del complemento de QGIS segun los logs del gateway, con selector de periodo
	@$(LIB)
	banner 'USO PLUGIN' 'complemento de QGIS'
	periodo=$$(pick 'Periodo' '30 dias' '7 dias' 'todo')
	case "$$periodo" in
		'7 dias') dias=7 ;;
		'todo') dias=0 ;;
		*) dias=30 ;;
	esac
	rule
	./scripts/uso-plugin-qgis.sh "$$dias"

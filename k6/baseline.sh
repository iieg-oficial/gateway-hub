#!/usr/bin/env bash
set -euo pipefail

[ $# -eq 1 ] || { printf 'uso: %s <reporte-de-carga>\n' "$0" >&2; exit 2; }

reporte=$1
destino="$(dirname "$0")/baseline.json"
[ -s "$reporte/summary.json" ] || { printf 'sin summary.json en %s\n' "$reporte" >&2; exit 1; }

jq --arg corrida "$(basename "$reporte")" \
    --arg commit "$(cat "$reporte/commit.txt" 2>/dev/null || printf '-')" \
    '{
        corrida: $corrida,
        commit: $commit,
        margen: 0.3,
        holgura_ms: 50,
        error_max: 0.01,
        rutas: (.metrics
            | to_entries
            | map(select(.key | startswith("http_req_duration{ruta:")))
            | map({key: (.key | sub("^.*ruta:"; "") | rtrimstr("}")), value: {p95: (.value["p(95)"] | round)}})
            | from_entries)
    }' "$reporte/summary.json" > "$destino.tmp"
mv "$destino.tmp" "$destino"
cat "$destino"

#!/usr/bin/env bash
set -euo pipefail

uso() {
    printf 'uso: %s <reporte> [reporte-anterior]\n' "$0" >&2
    exit 2
}

[ $# -ge 1 ] && [ $# -le 2 ] || uso

rutas() {
    jq -r '.metrics | keys[] | select(startswith("http_req_duration{ruta:")) | sub("^.*ruta:"; "") | rtrimstr("}")' \
        "$1/summary.json" | sort
}

p95() {
    jq -r --arg r "$2" '.metrics["http_req_duration{ruta:" + $r + "}"]["p(95)"] // empty' "$1/summary.json"
}

errores() {
    jq -r --arg r "$2" '.metrics["http_req_failed{ruta:" + $r + "}"].value // .metrics.http_req_failed.value' \
        "$1/summary.json"
}

nueva=$1

if [ $# -eq 1 ]; then
    commit=$(cat "$nueva/commit.txt" 2>/dev/null || printf '-')
    total=$(jq -r '.metrics.http_reqs.count' "$nueva/summary.json")
    celdas=''
    for r in $(rutas "$nueva"); do
        celdas+=$(printf ' %s %.0f ms /' "$r" "$(p95 "$nueva" "$r")")
    done
    printf '| %s | `%s` | %s | %.2f %% |%s |  |\n' \
        "$(basename "$nueva")" "$commit" "$total" \
        "$(jq -r '.metrics.http_req_failed.value * 100' "$nueva/summary.json")" "${celdas%/}"
    exit 0
fi

anterior=$2
printf '%-12s %12s %12s %9s %10s\n' 'ruta' 'p95 antes' 'p95 ahora' 'cambio' 'error'
for r in $(rutas "$nueva"); do
    ahora=$(p95 "$nueva" "$r")
    antes=$(p95 "$anterior" "$r")
    err=$(errores "$nueva" "$r")
    if [ -n "$antes" ]; then
        awk -v r="$r" -v a="$antes" -v b="$ahora" -v e="$err" 'BEGIN {
            printf "%-12s %9.0f ms %9.0f ms %+8.0f %% %9.2f %%\n", r, a, b, (b - a) / a * 100, e * 100 }'
    else
        awk -v r="$r" -v b="$ahora" -v e="$err" 'BEGIN {
            printf "%-12s %12s %9.0f ms %9s %9.2f %%\n", r, "-", b, "nueva", e * 100 }'
    fi
done

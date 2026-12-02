#!/usr/bin/env bash
set -euo pipefail

DIAS="${1:-30}"
if ! [[ "$DIAS" =~ ^[0-9]+$ ]]; then
    echo "Uso: $0 [dias, 0 = todo]" >&2
    exit 2
fi

CONTENEDOR="$(docker compose ps -q nginx 2>/dev/null || true)"
if [ -z "$CONTENEDOR" ]; then
    echo "No encuentro el contenedor nginx del gateway (corre esto desde la raiz de gateway-hub)" >&2
    exit 1
fi
command -v python3 >/dev/null || { echo "Falta python3 en el host" >&2; exit 1; }

docker exec "$CONTENEDOR" sh -c 'cat /var/log/nginx/plugin-qgis/*.log 2>/dev/null || true' \
    | python3 -c '
import json
import sys
from collections import Counter, defaultdict
from datetime import date, timedelta
from urllib.parse import parse_qs, urlsplit

dias = int(sys.argv[1])
desde = (date.today() - timedelta(days=dias)).isoformat() if dias else ""

def accion(uri: str) -> tuple[str, str]:
    partes = urlsplit(uri)
    ruta = partes.path
    query = {k.lower(): v[0] for k, v in parse_qs(partes.query).items()}
    peticion = query.get("request", "").lower()
    if ruta.startswith("/mapalab/api/layers/tree"):
        return "catalogo", ""
    if ruta.startswith("/mapalab/api/shares/"):
        return "compartido", ""
    if ruta.startswith("/mapalab/api/metadata"):
        return "metadata", query.get("layer", "")
    if ruta.startswith("/mapalab/api/periodicity"):
        return "periodo", query.get("layer", "")
    if ruta.startswith("/api/mapalab/eventos"):
        return "eventos", ""
    if ruta.startswith("/sextante/") and peticion == "getfeature":
        return "descarga", query.get("typename", query.get("typenames", ""))
    if ruta.startswith("/sextante/") and peticion == "getfeatureinfo":
        return "consulta", query.get("query_layers", "")
    if ruta.startswith("/acervo/"):
        return "assets", ""
    return "otro", ""

por_dia = defaultdict(Counter)
versiones = Counter()
acciones = Counter()
descargas = Counter()
for linea in sys.stdin:
    try:
        r = json.loads(linea)
    except ValueError:
        continue
    dia = r["time"][:10]
    if dia < desde:
        continue
    version = r["client"].split("/", 1)[-1]
    tipo, capa = accion(r["uri"])
    acciones[tipo] += 1
    if tipo == "catalogo":
        por_dia[dia][version] += 1
        versiones[version] += 1
    if tipo == "descarga" and capa and r["status"] < 400:
        descargas[capa] += 1

if not acciones:
    print("  Sin registros del complemento en el periodo.")
    sys.exit(0)

print("\n  Aperturas del catalogo por dia y version")
for dia in sorted(por_dia):
    detalle = ", ".join(f"{v}: {n}" for v, n in sorted(por_dia[dia].items()))
    print(f"    {dia}  {sum(por_dia[dia].values()):>5}  {detalle}")
print("\n  Aperturas por version")
for v, n in versiones.most_common():
    print(f"    {v:<12}{n:>7}")
print("\n  Peticiones por accion")
for a, n in acciones.most_common():
    print(f"    {a:<12}{n:>7}")
if descargas:
    print("\n  Capas mas descargadas")
    for c, n in descargas.most_common(10):
        print(f"    {n:>5}  {c}")
print()
' "$DIAS"

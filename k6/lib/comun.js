import http from 'k6/http';
import { check } from 'k6';

export const BASE_URL = __ENV.BASE_URL || 'https://portalito.iieg';

export const OPCIONES_BASE = {
    insecureSkipTLSVerify: __ENV.TLS_INSEGURO === '1',
    userAgent: 'Mozilla/5.0 (X11; Linux x86_64) iieg-k6',
};

const BBOX_JALISCO = '-11766000,2140000,-11299000,2607000';
const JALISCO = { xmin: -11766000, ymin: 2140000, xmax: -11299000, ymax: 2607000 };
const ORIGEN = 20037508.342789244;

export const RUTAS = {
    portada: '/mapalab/',
    salud: '/mapalab/api/health',
    catalogo: '/mapalab/api/layers/tree',
    wms: '/geoserver/wms?service=WMS&version=1.3.0&request=GetMap'
        + '&layers=general:limite_municipal&styles=&crs=EPSG:3857'
        + `&bbox=${BBOX_JALISCO}&width=512&height=512&format=image/png&transparent=true`,
    wfs: '/geoserver/wfs?service=WFS&version=2.0.0&request=GetFeature'
        + '&typeNames=general:cabeceras_municipales&outputFormat=application/json&count=200',
    sieej: '/sieej/',
};

export function umbralesPorRuta(metrica, reglas) {
    return Object.fromEntries(
        Object.keys(RUTAS).map((nombre) => [`${metrica}{ruta:${nombre}}`, reglas]),
    );
}

export function wmsAleatorio() {
    const zoom = 9 + Math.floor(Math.random() * 4);
    const lado = (2 * ORIGEN) / 2 ** zoom;
    const col = Math.floor((JALISCO.xmin + Math.random() * (JALISCO.xmax - JALISCO.xmin) + ORIGEN) / lado);
    const fila = Math.floor((JALISCO.ymin + Math.random() * (JALISCO.ymax - JALISCO.ymin) + ORIGEN) / lado);
    const xmin = col * lado - ORIGEN;
    const ymin = fila * lado - ORIGEN;
    const bbox = [xmin, ymin, xmin + lado, ymin + lado].map((v) => v.toFixed(2)).join(',');
    return RUTAS.wms.replace(`bbox=${BBOX_JALISCO}&width=512&height=512`, `bbox=${bbox}&width=256&height=256`);
}

export function pedir(nombre, ruta = RUTAS[nombre]) {
    const respuesta = http.get(`${BASE_URL}${ruta}`, { tags: { ruta: nombre } });
    check(respuesta, { [`${nombre} 200`]: (r) => r.status === 200 }, { ruta: nombre });
    return respuesta;
}

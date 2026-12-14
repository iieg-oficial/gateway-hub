import http from 'k6/http';
import { check } from 'k6';

export const BASE_URL = __ENV.BASE_URL || 'https://portalito.iieg';

export const OPCIONES_BASE = {
    insecureSkipTLSVerify: true,
    userAgent: 'Mozilla/5.0 (X11; Linux x86_64) iieg-k6',
};

const BBOX_JALISCO = '-11766000,2140000,-11299000,2607000';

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

export function pedir(nombre) {
    const respuesta = http.get(`${BASE_URL}${RUTAS[nombre]}`, { tags: { ruta: nombre } });
    check(respuesta, { [`${nombre} 200`]: (r) => r.status === 200 }, { ruta: nombre });
    return respuesta;
}

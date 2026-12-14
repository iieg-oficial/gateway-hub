import { sleep } from 'k6';
import { OPCIONES_BASE, pedir, umbralesPorRuta, wmsAleatorio } from './lib/comun.js';

const VUS = Number(__ENV.VUS || 20);

function leerBase() {
    try {
        return JSON.parse(open('./baseline.json'));
    } catch {
        return null;
    }
}

function umbrales(base) {
    if (!base) {
        return {
            ...umbralesPorRuta('http_req_duration', ['p(95)>=0']),
            ...umbralesPorRuta('http_req_failed', ['rate>=0']),
        };
    }
    const porRuta = Object.entries(base.rutas).map(([nombre, ruta]) => [
        `http_req_duration{ruta:${nombre}}`,
        [`p(95)<${Math.ceil(Math.max(ruta.p95 * (1 + base.margen), ruta.p95 + base.holgura_ms))}`],
    ]);
    return {
        http_req_failed: [`rate<${base.error_max}`],
        ...umbralesPorRuta('http_req_failed', ['rate>=0']),
        ...Object.fromEntries(porRuta),
    };
}

export const options = {
    ...OPCIONES_BASE,
    stages: [
        { duration: __ENV.SUBIDA || '1m', target: VUS },
        { duration: __ENV.MESETA || '3m', target: VUS },
        { duration: __ENV.BAJADA || '1m', target: 0 },
    ],
    thresholds: umbrales(leerBase()),
};

export default function () {
    pedir('portada');
    pedir('catalogo');
    for (let i = 0; i < 4; i += 1) {
        pedir('wms', wmsAleatorio());
    }
    pedir('wfs');
    pedir('sieej');
    pedir('salud');
    sleep(1 + Math.random() * 2);
}

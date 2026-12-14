import { sleep } from 'k6';
import { OPCIONES_BASE, pedir, umbralesPorRuta, wmsAleatorio } from './lib/comun.js';

const VUS = Number(__ENV.VUS || 20);

export const options = {
    ...OPCIONES_BASE,
    stages: [
        { duration: __ENV.SUBIDA || '1m', target: VUS },
        { duration: __ENV.MESETA || '3m', target: VUS },
        { duration: __ENV.BAJADA || '1m', target: 0 },
    ],
    thresholds: {
        ...umbralesPorRuta('http_req_duration', ['p(95)>=0']),
        ...umbralesPorRuta('http_req_failed', ['rate>=0']),
    },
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

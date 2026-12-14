import { sleep } from 'k6';
import { OPCIONES_BASE, RUTAS, pedir, umbralesPorRuta } from './lib/comun.js';

export const options = {
    ...OPCIONES_BASE,
    vus: 1,
    duration: '1m',
    thresholds: {
        http_req_failed: ['rate==0'],
        checks: ['rate==1'],
        ...umbralesPorRuta('http_req_duration', ['p(95)<2000']),
    },
};

export default function () {
    for (const nombre of Object.keys(RUTAS)) {
        pedir(nombre);
    }
    sleep(1);
}

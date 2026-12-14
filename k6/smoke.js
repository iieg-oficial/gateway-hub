import { sleep } from 'k6';
import { OPCIONES_BASE, RUTAS, pedir } from './lib/comun.js';

const umbralesPorRuta = Object.fromEntries(
    Object.keys(RUTAS).map((nombre) => [`http_req_duration{ruta:${nombre}}`, ['p(95)<2000']]),
);

export const options = {
    ...OPCIONES_BASE,
    vus: 1,
    duration: '1m',
    thresholds: {
        http_req_failed: ['rate==0'],
        checks: ['rate==1'],
        ...umbralesPorRuta,
    },
};

export default function () {
    for (const nombre of Object.keys(RUTAS)) {
        pedir(nombre);
    }
    sleep(1);
}

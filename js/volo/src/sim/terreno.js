// Aurora Squadron 3D — il terreno del prototipo: colline semplici su una griglia di altezze.
//
// La griglia è la stessa per la simulazione (urti, quota sul suolo) e per la grafica (la mesh usa proprio questi
// vertici e la stessa divisione in triangoli), così l'aereo si schianta esattamente dove si vede il suolo.
// Unità: metri. L'origine è al centro dell'area; y è la quota, il livello del mare è y = 0.
// Più avanti (Fase 3) la griglia arriverà da una mappa d'altezza disegnata per ogni mondo invece che dal rumore.

import { hash2, clamp } from './numeri.js';

export const CELLA = 40;          // lato di una cella della griglia (m)
export const CELLE = 160;         // celle per lato: 160 × 40 m = 6,4 km
export const META = (CELLE * CELLA) / 2;
export const LIVELLO_MARE = 0;

// rumore "a valori" con interpolazione morbida: solo + − × ÷, quindi deterministico
function rumore(x, z, seme) {
  const ix = Math.floor(x), iz = Math.floor(z);
  const fx = x - ix, fz = z - iz;
  const sx = fx * fx * (3 - 2 * fx), sz = fz * fz * (3 - 2 * fz);
  const a = hash2(ix, iz, seme), b = hash2(ix + 1, iz, seme);
  const c = hash2(ix, iz + 1, seme), d = hash2(ix + 1, iz + 1, seme);
  return a + (b - a) * sx + (c - a) * sz + (a - b - c + d) * sx * sz;
}

// costruisce la griglia delle altezze (CELLE+1)² punti, una volta sola per partita
export function creaTerreno(seme) {
  const n = CELLE + 1;
  const h = new Float64Array(n * n);
  for (let j = 0; j < n; j++) {
    for (let i = 0; i < n; i++) {
      const x = i * CELLA - META, z = j * CELLA - META;
      // colline larghe + dossi più piccoli
      let v = rumore(x / 900, z / 900, seme) * 1.0
            + rumore(x / 380, z / 380, seme + 1) * 0.45
            + rumore(x / 150, z / 150, seme + 2) * 0.16;
      v = v / 1.61;                                // circa in [0,1]
      v = v * v * (3 - 2 * v);                     // più valli e creste, meno pianure a metà
      let quota = -40 + v * 420;                   // da −40 m (laghi) a circa 380 m
      // verso i bordi il terreno sale: una corona di montagne fa da confine naturale
      const r = Math.sqrt(x * x + z * z) / META;
      if (r > 0.7) { const t = clamp((r - 0.7) / 0.3, 0, 1); quota += t * t * 650; }
      // al centro una conca dolce, dove si parte
      const c = Math.sqrt(x * x + z * z) / 700;
      if (c < 1) quota = quota * (0.35 + 0.65 * c * c) + (1 - c * c) * 10;
      h[j * n + i] = quota;
    }
  }
  return { seme, n, h };
}

// quota del suolo nel punto (x, z): stesso schema di triangoli della mesh (diagonale da (i,j+1) a (i+1,j))
export function quotaSuolo(t, x, z) {
  const gx = (x + META) / CELLA, gz = (z + META) / CELLA;
  const max = CELLE - 1e-9;
  const cx = clamp(gx, 0, max), cz = clamp(gz, 0, max);
  const i = Math.floor(cx), j = Math.floor(cz);
  const fx = cx - i, fz = cz - j;
  const n = t.n, h = t.h;
  const h00 = h[j * n + i], h10 = h[j * n + i + 1], h01 = h[(j + 1) * n + i], h11 = h[(j + 1) * n + i + 1];
  if (fx + fz <= 1) return h00 + (h10 - h00) * fx + (h01 - h00) * fz;
  return h11 + (h01 - h11) * (1 - fx) + (h10 - h11) * (1 - fz);
}

// quota "solida": il suolo o il pelo dell'acqua, il più alto dei due
export const quotaSolida = (t, x, z) => Math.max(quotaSuolo(t, x, z), LIVELLO_MARE);

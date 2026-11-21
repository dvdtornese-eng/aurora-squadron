// Aurora Squadron 3D — simulazione del volo, a passo fisso e deterministica.
//
// Tutto ciò che decide la partita sta qui: posizione e assetto dell'aereo, velocità, urti col suolo, colpi, bersagli.
// Non usa three.js, il tempo del browser né Math.random: dato lo stesso seme e la stessa sequenza di comandi, ogni
// dispositivo (e in futuro il server) arriva allo stesso stato, bit per bit. La grafica legge lo stato e basta.
//
// Un passo dura 1/60 s. Ogni passo riceve un "comando" già ridotto a numeri interi (vedi comandi.js):
//   sx, sy  da −100 a 100  (stick: destra/sinistra, su/giù; su = cabrata, già invertito se il giocatore lo vuole)
//   b       tasti a bit    (FUOCO, TURBO, FRENO) e opzioni (FACILE, AUTOFUOCO), così anche un cambio di opzione
//                          durante il volo resta nella registrazione.
//
// Assi: x a destra, y in alto, z verso chi guarda. L'aereo, senza rotazione, punta verso −z (come in three.js).

import { sen, cos, clamp, rng, impronta, GRADI } from './numeri.js';
import { creaTerreno, quotaSolida, META } from './terreno.js';

export const PASSO = 1 / 60;
export const HZ = 60;

export const TASTO = { FUOCO: 1, TURBO: 2, FRENO: 4, FACILE: 8, AUTOFUOCO: 16 };

// numeri del volo arcade (regolabili: sono la "sensazione" del prototipo)
export const REGOLE = {
  velCrociera: 95, velTurbo: 155, velFreno: 55, velMin: 45, velMax: 175,  // m/s
  rateBeccheggio: 1.25,     // rad/s a stick pieno (su/giù)
  rateRollioEsperto: 2.8,   // rad/s a stick pieno nel volo libero
  bancataMax: 68 * GRADI,   // inclinazione massima nel volo facile
  virata: 1.05,             // rad/s di virata a inclinazione piena
  quotaSicura: 75,          // m sopra il suolo: il volo facile non scende sotto
  raggioArea: 2500,         // oltre questa distanza dal centro l'aereo viene girato indietro
  raggioMuro: 2950,
  tetto: 1700,              // quota massima
  cadenzaColpi: 5,          // un colpo ogni 5 passi (12 al secondo)
  velColpo: 620, vitaColpo: 70, raggioBersaglio: 10,
  bersagli: 12,
};

// ---- quaternioni minimi (w, x, y, z) ----
// ruota il vettore v (array di 3) con il quaternione q, scrive in out
function ruota(q, vx, vy, vz, out) {
  const w = q[0], x = q[1], y = q[2], z = q[3];
  const tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx);
  out[0] = vx + w * tx + (y * tz - z * ty);
  out[1] = vy + w * ty + (z * tx - x * tz);
  out[2] = vz + w * tz + (x * ty - y * tx);
  return out;
}
function normalizza(q) {
  const l = Math.sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]);
  q[0] /= l; q[1] /= l; q[2] /= l; q[3] /= l;
}
// aggiunge una rotazione con velocità angolare (wx, wy, wz) in assi del MONDO per un tempo dt (primo ordine + normalizzazione)
function giraMondo(q, wx, wy, wz, dt) {
  const h = dt / 2, w = q[0], x = q[1], y = q[2], z = q[3];
  q[0] = w + h * (-wx * x - wy * y - wz * z);
  q[1] = x + h * (wx * w + wy * z - wz * y);
  q[2] = y + h * (wy * w + wz * x - wx * z);
  q[3] = z + h * (wz * w + wx * y - wy * x);
  normalizza(q);
}

// quaternione di una sola rotazione attorno all'asse y (rotta)
function qRotta(ang) { return [cos(ang / 2), 0, sen(ang / 2), 0]; }

// ---- creazione della partita ----
export function nuovaPartita(seme = 1) {
  const terreno = creaTerreno(seme);
  const caso = rng(seme ^ 0x5bd1e995);
  // bersagli fermi: palloni sparsi intorno al centro, sopra il suolo
  const bersagli = [];
  for (let k = 0; k < REGOLE.bersagli; k++) {
    const ang = (k / REGOLE.bersagli) * 6.283185307179586 + caso() * 0.4;
    const dist = 500 + caso() * 1600;
    const x = cos(ang) * dist, z = sen(ang) * dist;
    const y = quotaSolida(terreno, x, z) + 90 + caso() * 160;
    bersagli.push({ x, y, z, vivo: 1, colpitoAl: -1 });
  }
  const s = {
    seme, terreno, bersagli,
    passo: 0,
    pos: [0, 0, 900],            // si parte a sud del centro, verso nord
    q: qRotta(0),
    vel: REGOLE.velCrociera,
    // stato utile alla grafica e all'interfaccia (deterministico anch'esso)
    bancata: 0,                  // seno dell'inclinazione laterale, −1..1 (positivo = ala destra giù)
    suolo: 0,                    // quota del suolo sotto l'aereo
    avvisoConfine: 0, avvisoSuolo: 0,
    schianti: 0, fermoFino: -1,  // dopo uno schianto l'aereo ricompare dopo un attimo
    colpi: [], prossimoColpo: 0, spari: 0,
    centrati: 0, finitoAl: -1,
    eventi: [],                  // per suoni e vibrazione: la grafica li consuma, non entrano nell'impronta
  };
  s.pos[1] = quotaSolida(terreno, s.pos[0], s.pos[2]) + 220;
  return s;
}

const _F = [0, 0, 0], _U = [0, 0, 0], _R = [0, 0, 0], _T = [0, 0, 0];

// assi dell'aereo nel mondo: avanti, sopra, destra
export function assi(s, F = _F, U = _U, R = _R) {
  ruota(s.q, 0, 0, -1, F); ruota(s.q, 0, 1, 0, U); ruota(s.q, 1, 0, 0, R);
  return { F, U, R };
}

// ---- un passo di simulazione ----
export function passo(s, cmd) {
  const P = REGOLE, dt = PASSO;
  s.passo++;
  if (s.passo <= s.fermoFino) {           // dopo lo schianto: fermo finché non ricompare
    if (s.passo === s.fermoFino) ricompari(s);
    return;
  }
  const facile = (cmd.b & TASTO.FACILE) !== 0;
  const sx = clamp(cmd.sx, -100, 100) / 100, sy = clamp(cmd.sy, -100, 100) / 100;
  const { F, U, R } = assi(s);

  // inclinazione laterale rispetto all'orizzonte (seno), misurata sull'ala destra
  const orizz = Math.sqrt(Math.max(0.04, 1 - F[1] * F[1]));
  const b = clamp(-R[1] / orizz, -1, 1);
  s.bancata = b;

  let rollio = 0, beccheggio = 0, rotta = 0;   // velocità angolari: rollio e beccheggio sugli assi dell'aereo, rotta sull'asse verticale del mondo

  // quota libera sotto e davanti (si guarda 1,5 s avanti)
  const suolo = quotaSolida(s.terreno, s.pos[0], s.pos[2]);
  const avanti = quotaSolida(s.terreno, s.pos[0] + F[0] * s.vel * 1.5, s.pos[2] + F[2] * s.vel * 1.5);
  s.suolo = suolo;
  const libero = s.pos[1] - Math.max(suolo, avanti);
  s.avvisoSuolo = libero < P.quotaSicura * 1.2 && F[1] < 0.2 ? 1 : 0;

  if (facile) {
    // volo facile: lo stick laterale chiede un'inclinazione, l'aereo ci va da solo e torna dritto quando lo lasci
    const voluta = sx * sen(P.bancataMax);
    if (U[1] < 0.15) rollio = (b >= 0 ? -1 : 1) * 3;          // capovolto: si raddrizza
    else rollio = clamp((voluta - b) * 5, -2.6, 2.6);
    // su/giù: cabrata e picchiata; lasciato lo stick il muso torna sull'orizzonte
    beccheggio = Math.abs(sy) > 0.04 ? sy * P.rateBeccheggio : -F[1] * 1.6;
    // limiti dolci: niente verticali né picchiate a candela
    if (F[1] > 0.62) beccheggio = Math.min(beccheggio, (0.8 - F[1]) * 5);
    if (F[1] < -0.55) beccheggio = Math.max(beccheggio, (-0.72 - F[1]) * 5);
    // quota di sicurezza: sotto i 75 m dal suolo l'aereo tira su da solo
    if (libero < P.quotaSicura) beccheggio = Math.max(beccheggio, (P.quotaSicura - libero) / P.quotaSicura * 2.2 + 0.2);
    rotta = -P.virata * b;
  } else {
    // volo libero: lo stick comanda direttamente rollio e beccheggio, si può andare in giro della morte
    rollio = sx * P.rateRollioEsperto;
    beccheggio = sy * P.rateBeccheggio * 1.15;
    rotta = -P.virata * 0.55 * b * (U[1] > 0 ? 1 : -1);
  }

  // confine: oltre il raggio dell'area l'aereo viene girato verso il centro
  const d = Math.sqrt(s.pos[0] * s.pos[0] + s.pos[2] * s.pos[2]);
  s.avvisoConfine = d > P.raggioArea - 250 ? 1 : 0;
  if (d > P.raggioArea) {
    const cx = -s.pos[0] / d, cz = -s.pos[2] / d;
    const lato = F[2] * cx - F[0] * cz;           // >0: il centro è a sinistra
    const verso = F[0] * cx + F[2] * cz;          // 1: già rivolto al centro
    if (verso < 0.7) {
      const forza = clamp((d - P.raggioArea) / 200, 0.3, 1);
      rotta += (lato >= 0 ? 1 : -1) * 0.9 * forza;
      if (facile) rollio = clamp(((lato >= 0 ? -1 : 1) * 0.75 - b) * 4, -2.6, 2.6);
    }
  }
  // tetto
  if (s.pos[1] > P.tetto && F[1] > -0.3) beccheggio = Math.min(beccheggio, -0.6);

  // piccolo aiuto alla mira nel volo facile: con un bersaglio quasi nel mirino il muso ci scivola sopra
  let mirato = null, mDist = 0;
  for (const t of s.bersagli) {
    if (!t.vivo) continue;
    const dx = t.x - s.pos[0], dy = t.y - s.pos[1], dz = t.z - s.pos[2];
    const dd = Math.sqrt(dx * dx + dy * dy + dz * dz);
    if (dd > 750 || dd < 1) continue;
    const c = (dx * F[0] + dy * F[1] + dz * F[2]) / dd;
    if (c > 0.985 && (!mirato || dd < mDist)) { mirato = t; mDist = dd; }
  }
  if (facile && mirato) {
    const dx = (mirato.x - s.pos[0]) / mDist, dy = (mirato.y - s.pos[1]) / mDist, dz = (mirato.z - s.pos[2]) / mDist;
    // componenti dell'errore lungo destra e sopra dell'aereo
    const eR = dx * R[0] + dy * R[1] + dz * R[2], eU = dx * U[0] + dy * U[1] + dz * U[2];
    rotta += -eR * 1.2; beccheggio += eU * 1.2;
  }

  // applica le rotazioni: rollio attorno ad "avanti" (positivo = ala destra giù), beccheggio attorno a "destra"
  // (positivo = muso su), rotta attorno all'asse verticale del mondo (positivo = verso sinistra)
  const wx = F[0] * rollio + R[0] * beccheggio;
  const wy = F[1] * rollio + R[1] * beccheggio + rotta;
  const wz = F[2] * rollio + R[2] * beccheggio;
  giraMondo(s.q, wx, wy, wz, dt);

  // velocità: turbo e freno, in salita si rallenta e in picchiata si accelera
  const voluta = (cmd.b & TASTO.TURBO) ? P.velTurbo : (cmd.b & TASTO.FRENO) ? P.velFreno : P.velCrociera;
  ruota(s.q, 0, 0, -1, _T);
  s.vel += ((voluta - s.vel) * 0.9 - 9.8 * _T[1] * 0.6) * dt;
  s.vel = clamp(s.vel, P.velMin, P.velMax);
  s.pos[0] += _T[0] * s.vel * dt; s.pos[1] += _T[1] * s.vel * dt; s.pos[2] += _T[2] * s.vel * dt;

  // muro dell'area: non si esce mai
  const d2 = Math.sqrt(s.pos[0] * s.pos[0] + s.pos[2] * s.pos[2]);
  if (d2 > P.raggioMuro) { s.pos[0] *= P.raggioMuro / d2; s.pos[2] *= P.raggioMuro / d2; }

  // fuoco: a mano, oppure da solo quando un bersaglio è nel mirino
  const fuoco = (cmd.b & TASTO.FUOCO) || ((cmd.b & TASTO.AUTOFUOCO) && mirato && mDist < 650);
  if (fuoco && s.passo >= s.prossimoColpo) {
    s.prossimoColpo = s.passo + P.cadenzaColpi;
    const lato = (s.spari & 1) ? 1 : -1;               // a turno dall'ala destra e sinistra
    const v = P.velColpo + s.vel;
    s.colpi.push({
      x: s.pos[0] + R[0] * 3 * lato + _T[0] * 4, y: s.pos[1] + R[1] * 3 * lato + _T[1] * 4, z: s.pos[2] + R[2] * 3 * lato + _T[2] * 4,
      vx: _T[0] * v, vy: _T[1] * v, vz: _T[2] * v, fine: s.passo + P.vitaColpo,
    });
    s.spari++;
    s.eventi.push('sparo');
  }
  muoviColpi(s);

  // urto col suolo o con l'acqua
  if (s.pos[1] <= quotaSolida(s.terreno, s.pos[0], s.pos[2]) + 1.5) {
    s.schianti++;
    s.fermoFino = s.passo + 90;
    s.eventi.push('schianto');
  }
}

function muoviColpi(s) {
  const P = REGOLE, dt = PASSO, r2 = P.raggioBersaglio * P.raggioBersaglio;
  let k = 0;
  for (const c of s.colpi) {
    if (s.passo > c.fine) continue;
    const ex = c.vx * dt, ey = c.vy * dt, ez = c.vz * dt;
    let preso = false;
    for (const t of s.bersagli) {
      if (!t.vivo) continue;
      // distanza minima tra il tratto percorso in questo passo e il centro del pallone
      const ox = t.x - c.x, oy = t.y - c.y, oz = t.z - c.z;
      const ll = ex * ex + ey * ey + ez * ez;
      const u = clamp((ox * ex + oy * ey + oz * ez) / ll, 0, 1);
      const qx = ox - ex * u, qy = oy - ey * u, qz = oz - ez * u;
      if (qx * qx + qy * qy + qz * qz < r2) {
        t.vivo = 0; t.colpitoAl = s.passo; s.centrati++; preso = true;
        s.eventi.push('centro');
        if (s.centrati === s.bersagli.length) { s.finitoAl = s.passo; s.eventi.push('finito'); }
        break;
      }
    }
    if (preso) continue;
    c.x += ex; c.y += ey; c.z += ez;
    if (c.y < quotaSolida(s.terreno, c.x, c.z)) continue;   // finito nel suolo
    s.colpi[k++] = c;
  }
  s.colpi.length = k;
}

// dopo uno schianto: si riparte più in alto, dritti, con la stessa rotta
function ricompari(s) {
  const { F } = assi(s);
  let fx = F[0], fz = F[2];
  const l = Math.sqrt(fx * fx + fz * fz);
  if (l < 1e-6) { fx = 0; fz = -1; } else { fx /= l; fz /= l; }
  // rotta = angolo tale che (0,0,-1) ruotato attorno a y dia (fx, fz): fx = −sin a, fz = −cos a
  // si costruisce il quaternione dal semiangolo senza trigonometria: cos a = −fz, sin a = −fx
  const ca = -fz, sa = -fx;
  const ch = Math.sqrt(Math.max(0, (1 + ca) / 2));
  const sh = ch > 1e-6 ? sa / (2 * ch) : 1;
  s.q = [ch, 0, sh, 0]; normalizza(s.q);
  s.pos[1] = quotaSolida(s.terreno, s.pos[0], s.pos[2]) + 260;
  s.vel = REGOLE.velCrociera;
  s.colpi.length = 0;
  s.eventi.push('ricompare');
}

// impronta dello stato: due partite con lo stesso seme e gli stessi comandi devono dare lo stesso numero
export function improntaStato(s) {
  const v = [s.passo, s.pos[0], s.pos[1], s.pos[2], s.q[0], s.q[1], s.q[2], s.q[3], s.vel, s.schianti, s.centrati, s.finitoAl, s.spari, s.colpi.length];
  for (const t of s.bersagli) v.push(t.vivo, t.colpitoAl);
  for (const c of s.colpi) v.push(c.x, c.y, c.z);
  return impronta(v).toString(16).padStart(8, '0');
}

export { META };

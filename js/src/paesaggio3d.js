// Aurora Squadron — Paesaggio 3D: il terreno di ogni quadro come superficie con rilievi veri, acqua, strade, ferrovie
// e oggetti 3D (alberi, case, palazzi, rocce, strutture), costruito a pezzi mentre il quadro avanza.
//
// Il paesaggio nasce dallo stesso generatore del gioco 2D (sample() di terrain.js): colori, tipi di terreno
// (acqua, riva, prato, bosco, città, roccia, neve) e altezza. Così fiumi, strade e ferrovie stanno dove il gioco
// li aspetta: i mezzi a terra si muovono lungo gli stessi percorsi.
//
// Coordinate: x di gioco → X = x - W/2; la y del mondo (wy) → Y = wy · KY, con KY = 1/cos(inclinazione):
// con la camera ortografica inclinata, un punto a quota 0 cade esattamente sul suo pixel di gioco.
// Strade, ferrovie, rive e città restano vicine alla quota 0, quindi i mezzi a terra (disegnati sul gioco 2D)
// combaciano con ciò che si vede sotto.
import { THREE } from './tre.js';
import { CH, W } from './core.js';
import { THM, PALS, sample, themeEntry, roadOn, railOn, roadX, railX, typeAt, h2, ss, oR, oG, oB, oH, oT } from './terrain.js';

const BORDO = 24; // il terreno sborda ai lati, per coprire lo scossone dello schermo

// rilievo per mondo: [ampiezza in pixel di gioco, altezza del "livello del mare" nel generatore]
const RILIEVO = {
  river: [62, .1], medieval: [54, .1], jungle: [48, .1], desert: [80, 0], mountain: [60, .24], islands: [85, .39],
  ocean: [60, .39], city: [0, 0], alien: [56, .12], moon: [64, .3], volcano: [50, .08], citadel: [0, 0],
};
const QMAX = 56; // sotto la quota degli aerei (70): le montagne non coprono mai chi vola

const P = { KY: 1, passo: 8, propPasso: 11, ombre: true, scena: null, gruppo: null, pezzi: new Map(), lavoro: null, chiave: '', acqua: null, materiali: null };

// ---------- quota del terreno in un punto (e colori/tipo lasciati in oR, oG, oB, oT) ----------
function quota(x, wy) {
  sample(x, wy);
  const th = THM[themeEntry(wy)].th, [a, b] = RILIEVO[th] || [30, .1];
  let z;
  if (oT <= 1 && th !== 'moon') return oT === 0 ? -6 : -2; // fondo dell'acqua (o della lava)
  z = a * (oH - b);
  z = th === 'moon' ? z * .8 : Math.max(1.4, z + 1.4);
  // le cime si arrotondano verso QMAX invece di finire tagliate in piano
  if (z > 30) z = 30 + (QMAX - 30) * (1 - Math.exp(-(z - 30) / (QMAX - 30)));
  if (z > QMAX) z = QMAX;
  // strade e ferrovie corrono in piano: il rilievo si abbassa intorno a loro
  if (oT > 1) {
    if (roadOn(wy)) { const f = ss(9, 34, Math.abs(x - roadX(wy))); z = 1.4 + (z - 1.4) * f; }
    if (railOn(wy)) { const f = ss(8, 30, Math.abs(x - railX(wy))); z = 1.4 + (z - 1.4) * f; }
  }
  return z;
}

// ---------- materiali e geometrie condivise ----------
function texGrana() {
  // grana sottile del suolo: macchie chiare e scure intorno al bianco, ripetute su tutto il terreno
  const n = 128, c = document.createElement('canvas'); c.width = c.height = n;
  const g = c.getContext('2d'), im = g.createImageData(n, n), d = im.data;
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const v = 226 + 29 * (h2(x, y) * .55 + h2(x >> 2, y >> 2) * .45), i = (y * n + x) * 4;
    d[i] = d[i + 1] = d[i + 2] = v; d[i + 3] = 255;
  }
  g.putImageData(im, 0, 0);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4;
  return t;
}
function texOnde() {
  // normali dell'acqua: increspature morbide che scorrono (fanno luccicare il sole)
  const n = 128, c = document.createElement('canvas'); c.width = c.height = n;
  const g = c.getContext('2d'), im = g.createImageData(n, n), d = im.data;
  const h = (x, y) => Math.sin(x / n * 6.283 * 3 + Math.sin(y / n * 6.283 * 2) * 1.5) + Math.sin(y / n * 6.283 * 4 + x / n * 6.283);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const dx = h(x + 1, y) - h(x - 1, y), dy = h(x, y + 1) - h(x, y - 1), i = (y * n + x) * 4;
    d[i] = 128 + dx * 40; d[i + 1] = 128 + dy * 40; d[i + 2] = 255; d[i + 3] = 255;
  }
  g.putImageData(im, 0, 0);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function texStrada(ferrovia) {
  // strada: asfalto grigio con riga tratteggiata; ferrovia: massicciata, traversine e due rotaie
  const c = document.createElement('canvas'); c.width = 32; c.height = 64;
  const g = c.getContext('2d');
  if (ferrovia) {
    g.fillStyle = '#8a8178'; g.fillRect(0, 0, 32, 64);
    g.fillStyle = '#4a3a2c'; for (let y = 2; y < 64; y += 8) g.fillRect(4, y, 24, 4);
    g.fillStyle = '#d6d8dc'; g.fillRect(9, 0, 2, 64); g.fillRect(21, 0, 2, 64);
  } else {
    g.fillStyle = '#c8c8c8'; g.fillRect(0, 0, 32, 64);
    g.fillStyle = '#e0e0e0'; g.fillRect(0, 0, 2, 64); g.fillRect(30, 0, 2, 64);
    g.fillStyle = '#ffffff'; g.fillRect(15, 0, 2, 30);
  }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4;
  return t;
}

// tronchi e fusti stanno sotto le chiome: la loro ombra non si vede e costa
const SENZA_OMBRA = new Set(['tronco', 'tronchino', 'stipite']);
function geoZ(geo, z = 0) { geo.rotateX(Math.PI / 2); geo.translate(0, 0, z); return geo; } // asse verticale lungo Z
const GEO = {};
function geometrie() {
  if (GEO.ok) return GEO;
  GEO.chioma = new THREE.IcosahedronGeometry(1, P.passo === 6 ? 1 : 0); // 80 triangoli solo in qualità alta, 20 altrimenti GEO.chioma.scale(1, 1, .85); GEO.chioma.translate(0, 0, 1.7);
  GEO.tronco = geoZ(new THREE.CylinderGeometry(.16, .24, 1.4, 5), .7);
  GEO.cono = geoZ(new THREE.ConeGeometry(1, 2.8, 7), 2.2);
  GEO.tronchino = geoZ(new THREE.CylinderGeometry(.14, .2, 1, 5), .5);
  GEO.fronde = new THREE.IcosahedronGeometry(1, 0); GEO.fronde.scale(1.7, 1.7, .32); GEO.fronde.translate(0, 0, 3.3);
  GEO.stipite = geoZ(new THREE.CylinderGeometry(.1, .17, 3.3, 5), 1.65);
  GEO.scatola = new THREE.BoxGeometry(1, 1, 1); GEO.scatola.translate(0, 0, .5);
  GEO.tetto = geoZ(new THREE.ConeGeometry(.78, .7, 4), 1.35); GEO.tetto.rotateZ(Math.PI / 4);
  GEO.coperchio = new THREE.BoxGeometry(1.04, 1.04, .08); GEO.coperchio.translate(0, 0, 1.02);
  // hangar da campo: corpo chiaro, tetto metallico e portone scuro visibile dall'alto
  GEO.hangarBody = new THREE.BoxGeometry(1, 1, 1); GEO.hangarBody.translate(0, 0, .5);
  GEO.hangarRoof = new THREE.BoxGeometry(1.12, 1.08, .12); GEO.hangarRoof.translate(0, 0, 1.04);
  GEO.hangarDoor = new THREE.BoxGeometry(.72, .08, .58); GEO.hangarDoor.translate(0, .47, .55);
  GEO.hangarBand = new THREE.BoxGeometry(.84, .035, .035); GEO.hangarBand.translate(0, .52, .9);
  // piccolo pontile di legno/metallo che collega la spiaggia all'acqua
  GEO.pierDeck = new THREE.BoxGeometry(1, 1, .12); GEO.pierDeck.translate(0, 0, .72);
  GEO.pierPlank = new THREE.BoxGeometry(.055, .96, .07); GEO.pierPlank.translate(0, 0, .83);
  GEO.pierPile = geoZ(new THREE.CylinderGeometry(.045, .06, .7, 6), .35);
  GEO.pierPile.translate(0, 0, .3);
  GEO.striscia = new THREE.BoxGeometry(1.03, .12, .1); GEO.striscia.translate(0, 0, .78);
  GEO.roccia = new THREE.DodecahedronGeometry(1, 0); GEO.roccia.scale(1, .8, .62); GEO.roccia.translate(0, 0, .3);
  GEO.cactus = geoZ(new THREE.CylinderGeometry(.28, .34, 2, 6), 1);
  GEO.cristallo = geoZ(new THREE.ConeGeometry(.35, 2.4, 5), 1.2);
  GEO.cappello = new THREE.SphereGeometry(1, 9, 5, 0, Math.PI * 2, 0, Math.PI / 2); GEO.cappello.rotateX(Math.PI / 2); GEO.cappello.scale(1, 1, .7); GEO.cappello.translate(0, 0, 1.5);
  GEO.gambo = geoZ(new THREE.CylinderGeometry(.2, .3, 1.6, 6), .8);
  GEO.cupola = new THREE.SphereGeometry(1, 12, 6, 0, Math.PI * 2, 0, Math.PI / 2); GEO.cupola.rotateX(Math.PI / 2);
  GEO.gradino1 = new THREE.BoxGeometry(1, 1, .34); GEO.gradino1.translate(0, 0, .17);
  GEO.gradino2 = new THREE.BoxGeometry(.7, .7, .34); GEO.gradino2.translate(0, 0, .51);
  GEO.gradino3 = new THREE.BoxGeometry(.4, .4, .42); GEO.gradino3.translate(0, 0, .89);
  GEO.torre = geoZ(new THREE.CylinderGeometry(1, 1.05, 1, 8), .5);
  GEO.cuspide = geoZ(new THREE.ConeGeometry(1.2, 1, 8), 1.5);
  GEO.ok = true;
  return GEO;
}

// tipi di oggetto: le parti (geometria + colore), ognuna diventa un InstancedMesh per pezzo di terreno
const TIPI = {
  albero: ['chioma', 'tronco'], pino: ['cono', 'tronchino'], palma: ['fronde', 'stipite'], casa: ['scatola', 'tetto'], hangar: ['hangarBody', 'hangarRoof', 'hangarDoor', 'hangarBand'], pier: ['pierDeck', 'pierPlank', 'pierPile'],
  palazzo: ['scatola', 'coperchio'], blocco: ['scatola', 'striscia'], roccia: ['roccia'], cactus: ['cactus'],
  cristallo: ['cristallo'], fungo: ['cappello', 'gambo'], cupola: ['cupola'], tempio: ['gradino1', 'gradino2', 'gradino3'],
  torre: ['torre', 'cuspide'],
};
// parti che brillano da sole (non prendono luce: il bagliore le fa splendere)
const LUMINOSE = new Set(['cristallo', 'striscia']);

function materiali() {
  if (P.materiali) return P.materiali;
  const grana = texGrana();
  P.materiali = {
    suolo: new THREE.MeshLambertMaterial({ vertexColors: true, map: grana, color: new THREE.Color(1.1, 1.1, 1.1) }),
    oggetto: new THREE.MeshLambertMaterial({ flatShading: true }),
    luminoso: new THREE.MeshBasicMaterial({ fog: false }),
    strada: new THREE.MeshLambertMaterial({ map: texStrada(false) }),
    ferrovia: new THREE.MeshLambertMaterial({ map: texStrada(true) }),
  };
  return P.materiali;
}

// ---------- quale oggetto nasce in un punto, secondo mondo e tipo di terreno ----------
const _c = new THREE.Color();
const rgb = (a, k = 1) => [a[0] / 255 * k, a[1] / 255 * k, a[2] / 255 * k];
const hex = s => { _c.set(s); return [_c.r, _c.g, _c.b]; };
function oggettoPer(th, pal, t, r, r2, col) {
  const PPx = PALS[pal] || {};
  const tetto = () => hex(PPx.roofs ? PPx.roofs[Math.floor(r2 * PPx.roofs.length)] : '#8799a2');
  const chiaro = (k) => [col[0] * k, col[1] * k, col[2] * k];
  if (t === 9) {
    if (r > .86) return null;
    if (th === 'mountain') return { tipo: 'pino', s: 3.6 + r2 * 2.2, colori: [chiaro(1.15), [.3, .22, .16]] };
    if (th === 'islands' || th === 'ocean' || th === 'desert') return { tipo: 'palma', s: 2.8 + r2 * 1.6, colori: [chiaro(1.2), [.45, .34, .22]] };
    if (th === 'alien') return r > .5 ? null : r < .36 ? { tipo: 'fungo', s: 3 + r2 * 3, colori: [r2 < .5 ? [.16, .75, .68] : [.8, .36, .84], [.85, .82, .9]] }
      : { tipo: 'cristallo', s: 3 + r2 * 3, colori: [r2 < .5 ? [.35, 1.3, 1.2] : [1.15, .55, 1.4]] };
    if (th === 'jungle') return { tipo: 'albero', s: 6 + r2 * 3.5, colori: [chiaro(1.12), [.32, .24, .16]] };
    return { tipo: 'albero', s: 4 + r2 * 3, colori: [chiaro(1.15), [.34, .25, .18]] };
  }
  if (t === 8) {
    if (th === 'city') return r > .72 ? null : { tipo: 'palazzo', s: [9 + r2 * 6, 9 + h2(r2 * 1e4, 3) * 6, 10 + Math.pow(r, 1.6) * 44],
      colori: [pal === 'day' ? [.88, .86, .82].map(v => v * (.8 + r2 * .25)) : [[.92, .78, .74], [.78, .74, .86], [.86, .82, .7]][Math.floor(r2 * 3)].map(v => v * (.8 + r * .25)), [.74, .72, .7]] };
    if (th === 'citadel') return r > .7 ? null : { tipo: 'blocco', s: [10 + r2 * 10, 10 + r * 8, 8 + r2 * 18], colori: [[.52, .46, .62], [1.6, .4, 1.2]] };
    if (th === 'jungle') return r > .2 ? null : { tipo: 'hangar', s: [9 + r2 * 6, 11 + r * 5, 4 + r2 * 2.5], colori: [[.62, .66, .56], tetto(), [.22, .29, .3], [.82, .84, .76]] };
    if (th === 'islands' || th === 'ocean') return r > .78 ? null : { tipo: 'hangar', s: [10 + r2 * 8, 12 + r * 8, 4.5 + r2 * 3], colori: [[.76, .77, .7], tetto(), [.22, .3, .34], [.86, .86, .78]] };
    if (th === 'moon' || th === 'alien') return r > .45 ? null : { tipo: 'cupola', s: 5 + r2 * 5, colori: [th === 'moon' ? [.92, .93, .94] : [.5, .85, .8]] };
    if (th === 'volcano') return r > .5 ? null : { tipo: 'blocco', s: [8 + r2 * 6, 8 + r * 6, 5 + r2 * 6], colori: [[.24, .22, .22], [2.4, .9, .3]] };
    if (th === 'medieval' && r < .05) return { tipo: 'torre', s: [5, 5, 12 + r2 * 6], colori: [[.72, .68, .6], hex('#7a4a32')] };
    if (th === 'desert') return r > .75 ? null : { tipo: 'palazzo', s: [7 + r2 * 4, 7 + r * 4, 4 + r2 * 3], colori: [[.92, .82, .66], [.86, .76, .6]] };
    return r > .8 ? null : { tipo: 'casa', s: [6 + r2 * 4, 6 + h2(r2 * 1e4, 7) * 3, 4 + r * 2], colori: [[.9, .86, .76].map(v => v * (.85 + r2 * .15)), tetto()] };
  }
  if (t === 2 && (th === 'islands' || th === 'ocean') && r < .035) return { tipo: 'pier', s: [15 + r2 * 8, 2.8 + r * 2, 1], colori: [[.42, .45, .43], [.58, .6, .55], [.28, .32, .32]] };
  if (t === 6) return r < .28 ? { tipo: 'roccia', s: 3 + r2 * 5, colori: [chiaro(.95)] } : null;
  if (t === 3) {
    if (th === 'desert') return r < .025 ? { tipo: 'cactus', s: 2.4 + r2 * 1.4, colori: [[.3, .48, .23]] } : r < .045 ? { tipo: 'roccia', s: 2 + r2 * 3, colori: [chiaro(.9)] } : null;
    if (th === 'volcano' || th === 'moon') return r < .05 ? { tipo: 'roccia', s: 2 + r2 * 4, colori: [chiaro(.85)] } : null;
    if (th === 'alien') return r < .02 ? { tipo: 'cristallo', s: 2 + r2 * 2, colori: [[1.15, .55, 1.4]] } : null;
    if (th === 'river' || th === 'medieval') return r < .015 ? { tipo: 'albero', s: 4 + r2 * 2, colori: [[.3, .48, .2], [.34, .25, .18]] } : null;
  }
  return null;
}

// ---------- costruzione di un pezzo di terreno (a passi, per non bloccare il gioco) ----------
function* costruisci(k) {
  const passo = P.passo, KY = P.KY, y0 = k * CH;
  const nx = Math.round((W + 2 * BORDO) / passo), ny = Math.round(CH / passo);
  // griglia grezza con un margine di MG celle: serve alle rive (raggio 3), all'ammorbidimento e alle normali,
  // così i bordi tra un pezzo e l'altro escono identici
  const MG = 5, gw = nx + 1 + 2 * MG, gh = ny + 1 + 2 * MG, Z0 = new Float32Array(gw * gh), Z = new Float32Array(gw * gh), Wt = new Uint8Array(gw * gh), C = new Float32Array(gw * gh * 3);
  for (let j = 0; j < gh; j++) {
    const wy = y0 + (j - MG) * passo;
    for (let i = 0; i < gw; i++) {
      const x = -BORDO + (i - MG) * passo, q = j * gw + i;
      Z0[q] = quota(x, wy); Wt[q] = oT <= 1 ? 1 : 0;
      const acqua = oT <= 1 ? .72 : 1, v = (.95 + .1 * h2(i - MG, j - MG + k * ny)) * acqua;
      C[q * 3] = oR / 255 * v; C[q * 3 + 1] = oG / 255 * v; C[q * 3 + 2] = oB / 255 * v;
    }
    if (j % 6 === 5) yield;
  }
  // rive: la terra scende verso l'acqua che ha intorno (otto punti a tre celle)
  const RIVA = [[3, 0], [-3, 0], [0, 3], [0, -3], [2, 2], [-2, 2], [2, -2], [-2, -2]];
  const lunare = THM[themeEntry(y0 + CH / 2)].th === 'moon';
  for (let j = 3; j < gh - 3; j++) for (let i = 3; i < gw - 3; i++) {
    const q = j * gw + i; let z = Z0[q];
    if (!lunare && !Wt[q] && z > 1.4) { let n = 0; for (const [di, dj] of RIVA) n += Wt[q + dj * gw + di]; if (n) z = 1.4 + (z - 1.4) * (1 - n / 8) ** 2; }
    Z[q] = z;
  }
  // ammorbidimento 3x3: le rive e le cime non seguono più i quadretti della griglia
  for (let j = 4; j < gh - 4; j++) for (let i = 4; i < gw - 4; i++) {
    const q = j * gw + i;
    Z0[q] = (Z[q] * 4 + (Z[q - 1] + Z[q + 1] + Z[q - gw] + Z[q + gw]) * 2 + Z[q - gw - 1] + Z[q - gw + 1] + Z[q + gw - 1] + Z[q + gw + 1]) / 16;
  }
  Z.set(Z0);
  // quota del suolo finito in un punto del pezzo (per oggetti e strade)
  const suoloIn = (x, wy) => {
    const fi = (x + BORDO) / passo + MG, fj = (wy - y0) / passo + MG;
    const i = Math.max(MG - 1, Math.min(gw - MG, Math.floor(fi))), j = Math.max(MG - 1, Math.min(gh - MG, Math.floor(fj))), u = fi - i, w = fj - j, q = j * gw + i;
    return (Z[q] * (1 - u) + Z[q + 1] * u) * (1 - w) + (Z[q + gw] * (1 - u) + Z[q + gw + 1] * u) * w;
  };
  const nv = (nx + 1) * (ny + 1), pos = new Float32Array(nv * 3), nor = new Float32Array(nv * 3), col = new Float32Array(nv * 3), uv = new Float32Array(nv * 2);
  let v = 0;
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++, v++) {
    const q = (j + MG) * gw + (i + MG), X = -BORDO + i * passo - W / 2, Y = (y0 + j * passo) * KY;
    pos[v * 3] = X; pos[v * 3 + 1] = Y; pos[v * 3 + 2] = Z[q];
    const dx = (Z[q + 1] - Z[q - 1]) / (2 * passo), dy = (Z[q + gw] - Z[q - gw]) / (2 * passo * KY), l = Math.hypot(dx, dy, 1);
    nor[v * 3] = -dx / l; nor[v * 3 + 1] = -dy / l; nor[v * 3 + 2] = 1 / l;
    col.set([C[q * 3], C[q * 3 + 1], C[q * 3 + 2]], v * 3);
    uv[v * 2] = X / 40; uv[v * 2 + 1] = Y / 40;
  }
  const idx = [];
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const a = j * (nx + 1) + i, b = a + 1, c = a + nx + 1, d = c + 1;
    idx.push(a, b, d, a, d, c);
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  geo.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
  geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  geo.setIndex(idx);
  geo.computeBoundingSphere();
  const M = materiali(), gruppo = new THREE.Group();
  const suolo = new THREE.Mesh(geo, M.suolo); suolo.receiveShadow = true; gruppo.add(suolo);
  yield;

  // strade e ferrovie: nastri appoggiati al terreno (sopra l'acqua diventano ponti)
  for (const [on, fx, larg, mat, chiave] of [[roadOn, roadX, 16, M.strada, 'road'], [railOn, railX, 12, M.ferrovia, 'ferrovia']]) {
    const P3 = [], UV = [], I = [];
    let prima = -1;
    for (let wy = y0; wy <= y0 + CH; wy += 6) {
      if (!on(wy)) { prima = -1; continue; }
      const x = fx(wy), dxdy = (fx(wy + 2) - fx(wy - 2)) / 4 / KY, l = Math.hypot(1, dxdy), nxp = 1 / l, nyp = -dxdy / l;
      const z = Math.max(2.2, suoloIn(x, wy) + .7), X = x - W / 2, Y = wy * KY, h = larg / 2, n = P3.length / 3;
      P3.push(X - nxp * h, Y - nyp * h, z, X + nxp * h, Y + nyp * h, z);
      UV.push(0, wy / 64, 1, wy / 64);
      if (prima >= 0) I.push(n - 2, n - 1, n + 1, n - 2, n + 1, n);
      prima = n;
    }
    if (I.length) {
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(P3, 3));
      g.setAttribute('uv', new THREE.Float32BufferAttribute(UV, 2));
      g.setIndex(I); g.computeVertexNormals();
      const m = new THREE.Mesh(g, chiave === 'road' ? materialeStrada(mat) : mat);
      m.receiveShadow = true; gruppo.add(m);
    }
  }
  yield;

  // oggetti: una griglia con un po' di caso; nessun oggetto su strade e ferrovie
  const G3 = geometrie(), pp = P.propPasso, lista = {};
  const en = THM[themeEntry(y0 + CH / 2)], th = en.th, pal = en.pal;
  let conta = 0;
  for (let wy = y0 + pp / 2; wy < y0 + CH; wy += pp) {
    for (let x = -BORDO / 2; x < W + BORDO / 2; x += pp) {
      const r = h2(Math.round(x * 3.1), Math.round(wy * 1.7)), r2 = h2(Math.round(wy * 2.3), Math.round(x * 5.9) + 11);
      const px = x + (r2 - .5) * pp * .7, py = wy + (h2(Math.round(x), Math.round(wy)) - .5) * pp * .7;
      quota(px, py); const t = oT;
      if (t <= 2) continue;
      if (t === 8 && (th === 'city' || th === 'citadel') && (((px + 400) % 56) < 12 || ((py % 72) + 72) % 72 < 12)) continue; // vie tra gli isolati
      const z = suoloIn(px, py);
      if (roadOn(py) && Math.abs(px - roadX(py)) < 15) continue;
      if (railOn(py) && Math.abs(px - railX(py)) < 13) continue;
      const o = oggettoPer(th, pal, t, r, r2, rgb([oR, oG, oB]));
      if (!o) continue;
      (lista[o.tipo] ||= []).push({ x: px - W / 2, y: py * KY, z: z - .4, s: o.s, a: r * 6.283, colori: o.colori });
    }
    if (++conta % 4 === 0) yield;
  }
  const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _p = new THREE.Vector3(), _s = new THREE.Vector3(), _z = new THREE.Vector3(0, 0, 1), cl = new THREE.Color();
  for (const tipo in lista) {
    const L = lista[tipo], parti = TIPI[tipo];
    parti.forEach((parte, pi) => {
      const mesh = new THREE.InstancedMesh(G3[parte], LUMINOSE.has(parte) || (tipo === 'cristallo') ? M.luminoso : M.oggetto, L.length);
      L.forEach((o, n) => {
        const s = o.s;
        if (Array.isArray(s)) _s.set(s[0], s[1], s[2]); else _s.set(s, s, s);
        _q.setFromAxisAngle(_z, tipo === 'casa' || tipo === 'palazzo' || tipo === 'blocco' || tipo === 'tempio' ? Math.round(o.a / 1.57) * 1.57 + (o.a % .3) - .15 : o.a);
        _p.set(o.x, o.y, o.z);
        mesh.setMatrixAt(n, _m.compose(_p, _q, _s));
        const c = o.colori[Math.min(pi, o.colori.length - 1)];
        mesh.setColorAt(n, cl.setRGB(c[0], c[1], c[2]));
      });
      mesh.castShadow = P.ombre && !LUMINOSE.has(parte) && !SENZA_OMBRA.has(parte); mesh.receiveShadow = true;
      mesh.computeBoundingSphere();
      gruppo.add(mesh);
    });
  }
  return gruppo;
}
const MAT_STRADA = new Map();
function materialeStrada(base) {
  // la strada prende il colore del mondo (sterrato nel medioevo, asfalto in città)
  const en = THM[THM.length - 1], pp = PALS[en.pal] || {}, c = pp.road || [96, 90, 84];
  const k = c.join(',');
  if (!MAT_STRADA.has(k)) { const m = base.clone(); m.color.setRGB(c[0] / 255 * 1.6, c[1] / 255 * 1.6, c[2] / 255 * 1.6); MAT_STRADA.set(k, m); }
  return MAT_STRADA.get(k);
}

// ---------- acqua: una superficie trasparente a quota 0, con increspature che luccicano ----------
const ACQUE = {
  river: { c: [70, 140, 160], o: .5 }, medieval: { c: [70, 130, 150], o: .5 }, jungle: { c: [110, 96, 60], o: .55 },
  desert: { c: [60, 150, 155], o: .5 }, mountain: { c: [70, 140, 170], o: .5 }, islands: { c: [30, 130, 170], o: .45 },
  ocean: { c: [24, 110, 160], o: .45 }, city: { c: [50, 110, 140], o: .55 }, alien: { c: [60, 220, 130], o: .6, e: .35 },
  volcano: { c: [240, 96, 24], o: .9, e: .75 }, citadel: { c: [200, 70, 150], o: .8, e: .38 },
};
function creaAcqua() {
  const m = new THREE.MeshPhongMaterial({ transparent: false, opacity: .5, depthWrite: false, shininess: 80, specular: new THREE.Color(.5, .5, .5), normalMap: texOnde(),
    blending: THREE.CustomBlending, blendSrc: THREE.SrcAlphaFactor, blendDst: THREE.OneMinusSrcAlphaFactor });
  m.normalScale.set(.5, .5);
  m.normalMap.repeat.set(6, 10);
  const acqua = new THREE.Mesh(new THREE.PlaneGeometry(W + 4 * BORDO, 2000), m);
  acqua.receiveShadow = true;
  const g = new THREE.Group(); g.renderOrder = 1; g.add(acqua);
  P.scena.add(g);
  P.acqua = acqua;
}
function aggiornaAcqua(th, yCentro, t) {
  const a = ACQUE[th], m = P.acqua.material;
  P.acqua.visible = !!a;
  if (!a) return;
  P.acqua.position.set(0, yCentro, .3);
  if (P.acquaTh !== th) {
    P.acquaTh = th;
    m.color.setRGB(a.c[0] / 255, a.c[1] / 255, a.c[2] / 255);
    m.emissive.setRGB(a.c[0] / 255 * (a.e || 0), a.c[1] / 255 * (a.e || 0), a.c[2] / 255 * (a.e || 0));
    m.opacity = a.o;
  }
  m.normalMap.offset.set(t * .012, t * .02);
}

// ---------- gestione dei pezzi mentre il quadro scorre ----------
function avviaPaesaggio(scena, qualita, ky) {
  P.scena = scena; P.KY = ky;
  P.passo = qualita === 'alta' ? 6 : qualita === 'media' ? 8 : 12;
  P.propPasso = qualita === 'alta' ? 10 : qualita === 'media' ? 12 : 16;
  P.ombre = qualita !== 'bassa';
  P.gruppo = new THREE.Group(); scena.add(P.gruppo);
  creaAcqua();
}
function svuota() {
  for (const g of P.pezzi.values()) { P.gruppo.remove(g); liberaGruppo(g); }
  P.pezzi.clear(); P.lavoro = null;
}
function liberaGruppo(g) { g.traverse(o => { if (o.isMesh && o.geometry && !Object.values(GEO).includes(o.geometry)) o.geometry.dispose(); if (o.isInstancedMesh) o.dispose(); }); }

// un lavoro di costruzione avanza fino alla scadenza (in millisecondi da ora) o fino alla fine
function avanza(lavoro, fino) {
  for (;;) {
    const r = lavoro.gen.next();
    if (r.done) { P.pezzi.set(lavoro.k, r.value); P.gruppo.add(r.value); return true; }
    if (performance.now() > fino) return false;
  }
}
function aggiornaPaesaggio(G, t) {
  if (!P.gruppo) return;
  // nuovo quadro (o nuovo copione): tutto il paesaggio si rifà
  const chiave = G.level + ':' + G.lvlStart + ':' + THM.length + ':' + (THM[0] && THM[0].th);
  if (chiave !== P.chiave || P.thm !== THM) { P.chiave = chiave; P.thm = THM; svuota(); }
  const k0 = Math.floor((G.scroll - 70) / CH), k1 = Math.floor((G.scroll + 660) / CH);
  for (const [k, g] of P.pezzi) if (k < k0 - 1 || k > k1 + 3) { P.gruppo.remove(g); liberaGruppo(g); P.pezzi.delete(k); }
  // i pezzi sullo schermo devono esserci subito; il prossimo si prepara un po' per fotogramma
  for (let k = k0; k <= k1; k++) if (!P.pezzi.has(k)) {
    const l = P.lavoro && P.lavoro.k === k ? P.lavoro : { k, gen: costruisci(k) };
    avanza(l, Infinity); if (P.lavoro === l) P.lavoro = null;
  }
  if (!P.lavoro) for (let k = k1 + 1; k <= k1 + 2; k++) if (!P.pezzi.has(k)) { P.lavoro = { k, gen: costruisci(k) }; break; }
  if (P.lavoro && avanza(P.lavoro, performance.now() + 3)) P.lavoro = null;
  const th = (THM[themeEntry(G.scroll + 320)] || {}).th;
  aggiornaAcqua(th, (G.scroll + 320) * P.KY, t);
}
// quota del terreno sotto un punto di gioco (per chi vuole appoggiarsi al suolo)
const quotaSuolo = (x, wy) => quota(x, wy);

export { avviaPaesaggio, aggiornaPaesaggio, quotaSuolo, typeAt };

// Aurora Squadron — Scena 3D vera (three.js): terreno sotto una camera inclinata, luce del sole con ombre, nebbia,
// nuvole a strati, aerei 3D, esplosioni a particelle e bagliore (bloom).
//
// Il gioco resta sul piano 2D di sempre (360×640 "pixel di gioco"): collisioni, copioni e comandi non cambiano.
// La scena 3D è costruita in modo che ogni punto del gioco, a qualunque quota, cada esattamente nel suo pixel:
// per metterlo nel mondo si lancia un raggio dalla camera attraverso quel pixel e lo si ferma alla quota voluta.
// Così il canvas 2D sopra (proiettili, boss, scritte, HUD) resta allineato al millimetro con il 3D sotto.
import { THREE, luce } from './tre.js';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { FPAL, H, Q, W, clamp, cv } from './core.js';
import { CLOUDS } from './sprites2d.js';
import { PILOTS } from './campaign.js';
import { HAS3D, SPR, mkEnemy, mkHeroModel } from './models.js';
import { MIST } from './actors2d.js';
import { decorEntry } from './terrain.js';

// ---------- qualità: alta (PC), media (telefoni e tablet), bassa (quando i fotogrammi non bastano) ----------
const PRESET = {
  alta: { dpr: 2, terreno: 2, ombre: 2048, bloom: true, griglia: [12, 22], strati: 3 },
  media: { dpr: 1.5, terreno: 1.5, ombre: 1024, bloom: true, griglia: [8, 14], strati: 2 },
  bassa: { dpr: 1, terreno: 1, ombre: 0, bloom: false, griglia: [6, 10], strati: 1 },
};
const parametri = new URLSearchParams(location.search);
const touchFirst = matchMedia('(pointer: coarse)').matches;

// quote (in pixel di gioco sopra il terreno)
const QUOTA = { aria: 70, nuvoleBasse: 34, nuvoleAlte: 150, particelle: 48, eroe: 74 };
const INCLINAZIONE = 24 * Math.PI / 180; // la camera guarda in avanti (verso l'alto dello schermo), come un inseguitore
const DIST = 820;

const R = {
  ok: false, livello: 'alta', p: null, renderer: null, scena: null, cam: null, composer: null, bloom: null,
  terreno: null, tcv: null, tctx: null, ttex: null, sole: null, emi: null,
  modelli: new Map(), // entità del gioco → oggetto 3D
  stampi: new Map(), tavolozza: null, nuvole: [], fuoco: null, fumo: null, eroiMenu: null,
};

// ---------- proiezione: pixel di gioco + quota → punto nel mondo ----------
const _v = new THREE.Vector3(), _d = new THREE.Vector3();
function aMondo(x, y, quota, out = new THREE.Vector3()) {
  _v.set(x / W * 2 - 1, 1 - y / H * 2, .5).unproject(R.cam);
  _d.copy(_v).sub(R.cam.position).normalize();
  const t = (quota - R.cam.position.z) / _d.z;
  return out.copy(R.cam.position).addScaledVector(_d, t);
}
// fattore di scala apparente a una quota: con la prospettiva ciò che vola più in alto sembra più grande;
// lo si riporta un po' verso la misura degli sprite di prima, lasciando un filo di profondità
function scalaQuota(x, y, quota) {
  const a = aMondo(x, y, quota, new THREE.Vector3()), b = aMondo(x, y, 0, new THREE.Vector3());
  const da = a.distanceTo(R.cam.position), db = b.distanceTo(R.cam.position);
  return Math.pow(da / db, .7);
}

// ambiente per i riflessi: cupola con cielo, orizzonte e terra, più due pannelli luminosi tenui
function studio() {
  const es = new THREE.Scene(), geo = new THREE.SphereGeometry(50, 32, 16), col = [], P = geo.attributes.position;
  for (let i = 0; i < P.count; i++) {
    const z = P.getZ(i) / 50, sky = [.62, .74, .95], hor = [1, .9, .76], gnd = [.16, .15, .14], t = z > 0 ? Math.pow(z, .55) : 0;
    col.push(...(z > 0 ? sky.map((v, k) => hor[k] + (v - hor[k]) * t) : hor.map((v, k) => v + (gnd[k] - v) * Math.min(1, -z * 3))));
  }
  geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  es.add(new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide })));
  const pannello = (x, y, z, lato, k) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(lato, lato), new THREE.MeshBasicMaterial({ color: new THREE.Color(k, k, k), side: THREE.DoubleSide }));
    m.position.set(x, y, z); m.lookAt(0, 0, 0); es.add(m);
  };
  pannello(-22, 26, 32, 18, 3.2); pannello(26, -18, 16, 12, 1.3);
  return es;
}

// ---------- avvio ----------
function avvia3D() {
  if (R.ok || R.fallito) return R.ok;
  if (!HAS3D || parametri.get('2d') === '1') { R.fallito = true; return false; }
  try {
    const scelto = parametri.get('q');
    R.livello = PRESET[scelto] ? scelto : touchFirst ? 'media' : 'alta';
    R.p = PRESET[R.livello];

    const c3 = document.createElement('canvas');
    c3.id = 'c3'; c3.setAttribute('aria-hidden', 'true');
    cv.parentNode.insertBefore(c3, cv);
    const renderer = new THREE.WebGLRenderer({ canvas: c3, antialias: R.livello !== 'bassa', powerPreference: 'high-performance' });
    renderer.outputColorSpace = THREE.LinearSRGBColorSpace; // stessi colori "dipinti" del gioco 2D
    renderer.toneMapping = THREE.NoToneMapping;
    renderer.shadowMap.enabled = R.p.ombre > 0;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    R.renderer = renderer;

    const scena = new THREE.Scene();
    R.scena = scena;
    const cam = new THREE.PerspectiveCamera(34, W / H, 50, 5000);
    cam.up.set(0, 1, 0);
    cam.position.set(0, -DIST * Math.sin(INCLINAZIONE), DIST * Math.cos(INCLINAZIONE));
    cam.lookAt(0, 0, 0);
    cam.updateMatrixWorld(); cam.updateProjectionMatrix();
    R.cam = cam;
    scena.fog = new THREE.Fog(0xdde6ea, DIST * 1.05, DIST * 3.2);

    // luce: cielo/terra + sole in alto a sinistra (come le ombre dipinte del terreno), con ombre vere
    // intensità tarate perché un terreno piatto illuminato resti del colore dipinto (cielo + sole ≈ 1)
    R.emi = new THREE.HemisphereLight(0xe8f0ff, 0x4a4436, luce(.62));
    scena.add(R.emi);
    const sole = new THREE.DirectionalLight(0xfff1dc, luce(.55));
    sole.position.set(-420, 520, 900); sole.target.position.set(0, 0, 0);
    scena.add(sole, sole.target);
    if (R.p.ombre) {
      sole.castShadow = true;
      sole.shadow.mapSize.set(R.p.ombre, R.p.ombre);
      const sc = sole.shadow.camera; sc.left = -520; sc.right = 520; sc.top = 720; sc.bottom = -720; sc.near = 200; sc.far = 2400; sc.updateProjectionMatrix();
      sole.shadow.bias = -.0006; sole.shadow.normalBias = .6; sole.shadow.radius = 3;
    }
    R.sole = sole;
    // riflessi dei metalli
    // (lo stesso "studio" morbido usato per cuocere gli sprite: cielo, orizzonte caldo, terra scura, due pannelli)
    const pm = new THREE.PMREMGenerator(renderer);
    // solo sui modelli (vedi stampo()): sul terreno dipinto i riflessi del cielo lo sbiadirebbero
    R.ambiente = pm.fromScene(studio(), .02).texture;
    pm.dispose();

    creaTerreno();
    creaParticelle();

    const composer = new EffectComposer(renderer);
    composer.addPass(new RenderPass(scena, cam));
    if (R.p.bloom) {
      // soglia 1.4: brillano solo le cose molto più luminose del bianco (fiamme, fuoco, luci emissive), non il terreno chiaro
      R.bloom = new UnrealBloomPass(new THREE.Vector2(W, H), .5, .35, 1.4);
      composer.addPass(R.bloom);
    }
    composer.addPass(new OutputPass());
    R.composer = composer;
    R.ok = true;
    adatta();
  } catch (e) {
    R.fallito = true; R.ok = false;
    try { document.getElementById('c3')?.remove(); } catch (_) { }
  }
  return R.ok;
}

// la qualità scende da sola se i fotogrammi non bastano (Q.low lo decide il ciclo di gioco)
function forseAbbassa() {
  if (Q.low && R.livello !== 'bassa') {
    R.livello = R.livello === 'alta' ? 'media' : 'bassa'; R.p = PRESET[R.livello];
    if (!R.p.bloom && R.bloom) { R.composer.removePass(R.bloom); R.bloom = null; }
    if (!R.p.ombre) { R.renderer.shadowMap.enabled = false; R.sole.castShadow = false; }
    R.dimTerreno = 0; Q.low = 0; Q.slow = 0;
  }
}

function adatta() {
  const css = cv.getBoundingClientRect();
  const d = Math.min(window.devicePixelRatio || 1, R.p.dpr, Q.dprCap);
  const w = Math.max(1, Math.round(css.width)), h = Math.max(1, Math.round(css.height));
  if (R.dim === `${w}x${h}x${d}`) return;
  R.dim = `${w}x${h}x${d}`;
  R.renderer.setPixelRatio(d);
  R.renderer.setSize(w, h, false);
  R.composer.setPixelRatio(d);
  R.composer.setSize(w, h);
}

// ---------- terreno: una superficie piana i cui vertici cadono esattamente sotto i pixel del gioco ----------
function creaTerreno() {
  const [nx, ny] = R.p.griglia;
  const geo = new THREE.PlaneGeometry(1, 1, nx, ny);
  const pos = geo.attributes.position, uv = geo.attributes.uv, p = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) {
    const u = uv.getX(i), v = uv.getY(i);
    // il bordo esterno sborda un poco, per coprire anche lo scossone della camera
    const x = (u - .5) * 1.06 * W + W / 2, y = (1 - v - .5) * 1.06 * H + H / 2;
    aMondo(x, y, 0, p); pos.setXYZ(i, p.x, p.y, 0);
    uv.setXY(i, x / W, 1 - y / H);
  }
  geo.computeVertexNormals();
  R.tcv = document.createElement('canvas');
  R.tctx = R.tcv.getContext('2d');
  R.ttex = new THREE.CanvasTexture(R.tcv);
  R.ttex.wrapS = R.ttex.wrapT = THREE.ClampToEdgeWrapping;
  R.ttex.anisotropy = 4;
  const mat = new THREE.MeshLambertMaterial({ map: R.ttex });
  R.terreno = new THREE.Mesh(geo, mat);
  R.terreno.receiveShadow = true;
  R.scena.add(R.terreno);
  dimensionaTerreno();
}
function dimensionaTerreno() {
  const k = R.p.terreno;
  R.tcv.width = Math.round(W * k); R.tcv.height = Math.round(H * k);
  R.tctx.setTransform(k, 0, 0, k, 0, 0);
  R.dimTerreno = k;
}
// il disegno del terreno (pezzi dipinti, crateri, mezzi a terra) avviene su questo canvas, poi diventa la texture
function contestoTerreno() {
  if (R.dimTerreno !== R.p.terreno) { dimensionaTerreno(); R.ttex.dispose(); }
  return R.tctx;
}

// ---------- modelli 3D degli aerei (uno stampo per tipo, copiato per ogni aereo in volo) ----------
function stampo(chiave, crea) {
  let s = R.stampi.get(chiave);
  if (!s) {
    s = crea();
    const fatti = new Set();
    s.traverse(o => {
      if (!o.isMesh) return;
      o.castShadow = true; o.receiveShadow = false;
      for (const m of [].concat(o.material)) if (m.isMeshStandardMaterial && !fatti.has(m)) {
        fatti.add(m); m.envMap = R.ambiente; m.envMapIntensity *= .5; // qui c'è già la luce del cielo: metà riflesso
      }
    });
    R.stampi.set(chiave, s);
  }
  return s;
}
function chiaveAereo(e) {
  if (e.k === 'prop') return 'drone' + Math.max(0, FPAL.indexOf(e.pal));
  if (e.k === 'heli') return e.heavy ? 'heliH' : 'heli';
  return e.k;
}
function creaAereo(chiave) {
  if (chiave.startsWith('drone')) return mkEnemy('drone', +chiave.slice(5));
  if (chiave === 'heliH') return mkEnemy('heli', 1);
  return mkEnemy(chiave);
}
const SCALA = { drone: 1.3, jet: 1.12, dart: 1.12, fighter: 1, bomber: 1, heli: 1.1, heliH: 1.25 };

// un aereo nel mondo: guscio (direzione) → corpo (rollio) → modello
function nuovoVolatile(modello, scala) {
  const guscio = new THREE.Group(), corpo = new THREE.Group();
  corpo.add(modello.clone());
  corpo.scale.setScalar(scala);
  guscio.add(corpo);
  guscio.userData.corpo = corpo;
  R.scena.add(guscio);
  return guscio;
}
function colloca(o, x, y, quota, rot, rollio) {
  aMondo(x, y, quota, o.position);
  o.rotation.set(0, 0, -rot);
  o.userData.corpo.rotation.y = rollio;
  o.scale.setScalar(scalaQuota(x, y, quota));
}

// fiamme dei motori: un piccolo sprite luminoso (il bloom lo fa brillare)
let TEX_FIAMMA = null;
function texFiamma() {
  if (TEX_FIAMMA) return TEX_FIAMMA;
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(.25, 'rgba(255,255,255,.8)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
  return TEX_FIAMMA = new THREE.CanvasTexture(c);
}
function fiamma(colore, dim) {
  const m = new THREE.SpriteMaterial({ map: texFiamma(), color: new THREE.Color(colore).multiplyScalar(2.2), blending: THREE.AdditiveBlending, depthWrite: false, fog: false });
  const s = new THREE.Sprite(m); s.scale.set(dim, dim, 1); s.renderOrder = 2;
  return s;
}
function nuovoEroe(chiave) {
  const pl = PILOTS[chiave];
  const o = nuovoVolatile(stampo('eroe:' + chiave, () => mkHeroModel(chiave)), 1);
  o.userData.fiamme = pl.nozzles.map(([nx, ny]) => {
    const f = fiamma(pl.bolt[1], 14); f.position.set(nx, -ny - 3, 0); o.userData.corpo.add(f); return f;
  });
  return o;
}

// ---------- nuvole a strati: più veli sovrapposti a quote vicine danno spessore e parallasse ----------
const TEX_NUVOLE = new Map();
function texNuvola(i) {
  if (!TEX_NUVOLE.has(i)) { const t = new THREE.CanvasTexture(CLOUDS[i].c); TEX_NUVOLE.set(i, t); }
  return TEX_NUVOLE.get(i);
}
function nuovaNuvola(c) {
  const g = new THREE.Group(), n = R.p.strati;
  for (let k = 0; k < n; k++) {
    const chiaro = 1 - k * .1;
    const m = new THREE.MeshBasicMaterial({ map: texNuvola(c.i), transparent: true, depthWrite: false, color: new THREE.Color(chiaro, chiaro, chiaro * 1.02), fog: true });
    const piano = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), m);
    piano.userData.k = k;
    g.add(piano);
  }
  g.renderOrder = 1;
  R.scena.add(g);
  return g;
}

// ---------- esplosioni: particelle di fuoco (additive) e di fumo ----------
const MAXP = 600;
function sistemaParticelle(additivo) {
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(MAXP * 3), 3));
  geo.setAttribute('colore', new THREE.BufferAttribute(new Float32Array(MAXP * 4), 4));
  geo.setAttribute('dim', new THREE.BufferAttribute(new Float32Array(MAXP), 1));
  const mat = new THREE.ShaderMaterial({
    uniforms: { scala: { value: 1 } },
    vertexShader: `attribute vec4 colore;attribute float dim;uniform float scala;varying vec4 vC;
      void main(){vC=colore;vec4 mv=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mv;gl_PointSize=dim*scala/-mv.z;}`,
    fragmentShader: `varying vec4 vC;void main(){vec2 d=gl_PointCoord-.5;float r=length(d)*2.;if(r>1.)discard;
      float a=vC.a*smoothstep(1.,.15,r);gl_FragColor=vec4(vC.rgb*${additivo ? 'a' : '1.'},${additivo ? '1.' : 'a'});}`,
    transparent: true, depthWrite: false,
    blending: additivo ? THREE.AdditiveBlending : THREE.NormalBlending,
  });
  const punti = new THREE.Points(geo, mat);
  punti.frustumCulled = false;
  punti.renderOrder = additivo ? 4 : 3;
  R.scena.add(punti);
  return punti;
}
function creaParticelle() { R.fumo = sistemaParticelle(false); R.fuoco = sistemaParticelle(true); }

// ---------- aggiornamento della scena a ogni fotogramma ----------
const _col = new THREE.Color();
function aggiornaLuci(G) {
  const e = decorEntry(G.scroll + H / 2) || {};
  const nebbia = MIST[e.th] || MIST[e.pal] || [214, 226, 232];
  _col.setRGB(nebbia[0] / 255, nebbia[1] / 255, nebbia[2] / 255);
  R.scena.fog.color.lerp(_col, .04);
  // mondi bui (cittadella, luna, abisso): meno luce del cielo, così i modelli non sembrano incollati sopra
  const buio = ['citadel', 'moon', 'volcano', 'alien'].includes(e.th) || ['abyss', 'dusk', 'storm'].includes(e.pal);
  R.emi.intensity += (luce(buio ? .45 : .62) - R.emi.intensity) * .05;
}

function sincronizzaAerei(G, state) {
  const vivi = new Set();
  const tavolozza = SPR && SPR.fam;
  if (tavolozza !== R.tavolozza) { // i colori dei nemici cambiano con il mondo: si rifanno gli stampi
    for (const [k, o] of R.modelli) { R.scena.remove(o); } R.modelli.clear();
    for (const k of [...R.stampi.keys()]) if (!k.startsWith('eroe:')) R.stampi.delete(k);
    R.tavolozza = tavolozza;
  }
  for (const e of G.air) {
    if (e.x < -100 || e.gone || e.dead) continue;
    vivi.add(e);
    let o = R.modelli.get(e);
    const chiave = chiaveAereo(e);
    if (!o) { o = nuovoVolatile(stampo(chiave, () => creaAereo(chiave)), SCALA[chiave] || 1); R.modelli.set(e, o); }
    let rot, rollio;
    const banco = clamp((e.bank || 0) / .36, -1, 1);
    if (e.k === 'prop') { rot = e.ang + Math.PI / 2; rollio = banco * .78; }
    else if (e.k === 'heli') { rot = Math.PI; rollio = -clamp((e.vx || 0) / 55, -1, 1) * .5; }
    else { rot = (e.hd ?? Math.PI / 2) + Math.PI / 2; rollio = banco * .78; }
    colloca(o, e.x, e.y, QUOTA.aria, rot, rollio);
    o.visible = true;
  }
  // l'eroe (in partita) o la pattuglia dei quattro piloti (nel menu)
  const p = G.p;
  if (state === 'menu') {
    if (!R.eroiMenu) R.eroiMenu = ['vega', 'marco', 'kofi', 'zyx'].map(k => ({ k, o: nuovoEroe(k) }));
    const t = G.t, cyc = (t * 58) % (H + 460), by = H + 170 - cyc, bx = W / 2 + 46 * Math.sin(t * .33), bank = Math.cos(t * .33) * .32;
    const formazione = { vega: [0, 0], marco: [-52, 46], kofi: [52, 46], zyx: [0, 92] };
    for (const { k, o } of R.eroiMenu) {
      const [dx, dy] = formazione[k];
      colloca(o, bx + dx + Math.sin(t * 1.3 + dx) * 2, by + dy, QUOTA.eroe + 20, 0, -clamp(-bank * 2.4, -1, 1) * .78);
      o.scale.multiplyScalar(1.3); o.visible = true;
      for (const f of o.userData.fiamme) f.scale.setScalar(13 + Math.random() * 5);
    }
  } else if (R.eroiMenu) for (const { o } of R.eroiMenu) o.visible = false;

  if (state !== 'menu' && G.pilotKey) {
    if (!R.eroe || R.eroe.userData.chiave !== G.pilotKey) {
      if (R.eroe) R.scena.remove(R.eroe);
      R.eroe = nuovoEroe(G.pilotKey); R.eroe.userData.chiave = G.pilotKey;
    }
    const lampeggia = G.inv > 0 && state === 'play' && Math.floor(G.inv * 12) % 2;
    R.eroe.visible = !p.dead && !lampeggia;
    if (R.eroe.visible) {
      colloca(R.eroe, p.x, p.y, QUOTA.eroe, p.bank * .06, clamp(p.bank * 1.15, -1, 1) * .78);
      for (const f of R.eroe.userData.fiamme) f.scale.setScalar(12 + Math.random() * 7);
    }
  } else if (R.eroe) R.eroe.visible = false;

  for (const [e, o] of R.modelli) if (!vivi.has(e)) { R.scena.remove(o); R.modelli.delete(e); }
}

function sincronizzaNuvole(G) {
  while (R.nuvole.length < G.clouds.length) R.nuvole.push(null);
  for (let i = 0; i < R.nuvole.length; i++) {
    const c = G.clouds[i];
    let g = R.nuvole[i];
    if (!c) { if (g) g.visible = false; continue; }
    if (!g || g.userData.i !== c.i) { if (g) R.scena.remove(g); g = R.nuvole[i] = nuovaNuvola(c); g.userData.i = c.i; }
    g.visible = true;
    const cx = c.x + 110 * c.s, cy = c.y + 65 * c.s, quota = c.hi ? QUOTA.nuvoleAlte : QUOTA.nuvoleBasse;
    const alfa = c.hi ? c.a * .85 : c.a * .55;
    for (const piano of g.children) {
      const k = piano.userData.k, q = quota + k * 14;
      aMondo(cx + k * 6, cy - k * 4, q, piano.position);
      const s = scalaQuota(cx, cy, q);
      piano.scale.set(220 * c.s * s * (1 - k * .08), 130 * c.s * s * (1 - k * .08), 1);
      piano.quaternion.copy(R.cam.quaternion); // rivolto alla camera
      piano.material.opacity = alfa / (1 + k * .6);
    }
  }
}

function sincronizzaParticelle(G) {
  const fuoco = R.fuoco.geometry, fumo = R.fumo.geometry;
  const pf = fuoco.attributes.position.array, cf = fuoco.attributes.colore.array, df = fuoco.attributes.dim.array;
  const ps = fumo.attributes.position.array, cs = fumo.attributes.colore.array, ds = fumo.attributes.dim.array;
  let nf = 0, ns = 0;
  const p = new THREE.Vector3();
  for (const q of G.parts) {
    const a = Math.max(0, q.life / q.max);
    if (q.t === 'f' && nf < MAXP) {
      aMondo(q.x, q.y, QUOTA.particelle, p); pf.set([p.x, p.y, p.z], nf * 3);
      cf.set([2.4, (120 + a * 120) / 255 * 2.2, a * 160 / 255, a], nf * 4);
      df[nf++] = q.s * (.5 + a * .6) * 2.2;
    } else if (q.t === 's' && ns < MAXP) {
      aMondo(q.x, q.y, QUOTA.particelle + 6, p); ps.set([p.x, p.y, p.z], ns * 3);
      cs.set([.17, .17, .19, a * .5], ns * 4);
      ds[ns++] = q.s * (1.6 - a * .6) * 2.2;
    } else if (q.t === 'r' && nf < MAXP) { // onda d'urto: un punto grande e tenue
      aMondo(q.x, q.y, QUOTA.particelle, p); pf.set([p.x, p.y, p.z], nf * 3);
      cf.set([1, .94, .8, a * .35], nf * 4);
      df[nf++] = q.s * (1.8 - a) * 4.4;
    }
  }
  for (const [g, n] of [[fuoco, nf], [fumo, ns]]) {
    g.setDrawRange(0, n);
    for (const k of ['position', 'colore', 'dim']) g.attributes[k].needsUpdate = true;
  }
  // gl_PointSize è in pixel del canvas: si converte dai pixel di gioco
  const k = R.renderer.domElement.height / H * DIST;
  R.fuoco.material.uniforms.scala.value = k; R.fumo.material.uniforms.scala.value = k;
}

// disegna la scena; scossa: lo scossone dello schermo (in pixel di gioco)
function disegna3D(G, state, scossa) {
  if (!R.ok) return;
  forseAbbassa();
  adatta();
  R.ttex.needsUpdate = true;
  aggiornaLuci(G);
  sincronizzaAerei(G, state);
  sincronizzaNuvole(G);
  sincronizzaParticelle(G);
  const cssW = cv.getBoundingClientRect().width / W;
  R.renderer.domElement.style.transform = scossa ? `translate(${scossa[0] * cssW}px,${scossa[1] * cssW}px)` : '';
  R.composer.render();
}

const attivo3D = () => R.ok;
const livello3D = () => (R.ok ? R.livello : '2d');

const stato3D = () => R; // per le prove (window.__test.r3)
export { avvia3D, attivo3D, livello3D, contestoTerreno, disegna3D, aMondo, stato3D };

// Aurora Squadron 3D — la grafica: legge lo stato della simulazione e lo disegna. Non decide niente del gioco.
//
// Tutto è fatto di forme semplici (stile a poligoni bassi): terreno a facce piatte, aereo a pezzi, palloni-bersaglio.
// Qui si può usare Math liberamente: un fotogramma diverso tra due telefoni non cambia la partita.

import * as THREE from 'three';
import { CELLE, CELLA, META, quotaSolida, LIVELLO_MARE } from './sim/terreno.js';
import { assi, REGOLE } from './sim/volo.js';
import { rng } from './sim/numeri.js';

const CIELO_ALTO = new THREE.Color('#3f7fc4');
const CIELO_BASSO = new THREE.Color('#bfe2f2');
const NEBBIA = new THREE.Color('#c4e0ec');

export const QUALITA = {
  alta:  { dpr: 2,    alberi: 1800, ombre: true,  antialias: true },
  media: { dpr: 1.5,  alberi: 1100, ombre: false, antialias: true },
  bassa: { dpr: 1,    alberi: 500,  ombre: false, antialias: false },
};

export function creaScena(canvas, partita, livello) {
  const q = QUALITA[livello] || QUALITA.media;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: q.antialias, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, q.dpr));
  renderer.shadowMap.enabled = q.ombre;
  renderer.shadowMap.type = THREE.PCFShadowMap;

  const scena = new THREE.Scene();
  scena.background = NEBBIA.clone();
  scena.fog = new THREE.Fog(NEBBIA, 700, 3600);

  const camera = new THREE.PerspectiveCamera(62, 1, 1, 9000);

  // luci: sole caldo e cielo/terra
  const emi = new THREE.HemisphereLight('#dff1ff', '#5d6b3a', 1.15);
  scena.add(emi);
  const sole = new THREE.DirectionalLight('#fff1d6', 2.2);
  sole.position.set(-0.55, 0.75, 0.35).multiplyScalar(400);
  scena.add(sole, sole.target);
  if (q.ombre) {
    sole.castShadow = true;
    sole.shadow.mapSize.set(1024, 1024);
    const c = sole.shadow.camera; c.left = -60; c.right = 60; c.top = 60; c.bottom = -60; c.near = 10; c.far = 900;
    sole.shadow.bias = -0.0015;
  }

  scena.add(creaCielo());
  const { mesh: suolo, acqua } = creaTerrenoMesh(partita.terreno);
  scena.add(suolo, acqua);
  scena.add(creaAlberi(partita.terreno, q.alberi));
  scena.add(creaNuvole());

  const aereo = creaAereo();
  scena.add(aereo.gruppo);
  if (q.ombre) aereo.gruppo.traverse(o => { if (o.isMesh) o.castShadow = true; });

  const bersagli = partita.bersagli.map(t => { const m = creaPallone(); m.position.set(t.x, t.y, t.z); scena.add(m); return m; });

  // colpi: un solo disegno per tutti
  const colpi = new THREE.InstancedMesh(new THREE.BoxGeometry(0.35, 0.35, 7), new THREE.MeshBasicMaterial({ color: '#ffe27a', fog: false }), 64);
  colpi.count = 0; colpi.frustumCulled = false;
  scena.add(colpi);

  const scoppi = creaScoppi(scena);

  // stato della camera (morbida, con un leggero ritardo)
  const cam = { pos: new THREE.Vector3(), su: new THREE.Vector3(0, 1, 0), pronta: false };
  const tmp = { F: new THREE.Vector3(), U: new THREE.Vector3(), R: new THREE.Vector3(), q: new THREE.Quaternion(), p: new THREE.Vector3(), m: new THREE.Matrix4(), v: new THREE.Vector3(), mira: new THREE.Vector3() };

  function misura(w, h) {
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    // in verticale si allarga un po' il campo visivo, così si vede abbastanza intorno
    camera.fov = w < h ? 78 : 62;
    camera.updateProjectionMatrix();
  }

  // disegna: `prima` e `ora` sono pos/quaternione di due passi consecutivi, `a` quanto siamo tra i due (0..1)
  function disegna(s, prima, a, dt, tempo) {
    // posizione e assetto interpolati tra due passi (il passo fisso è 60 Hz, lo schermo può essere 90 o 120)
    const p = tmp.p.set(
      prima.pos[0] + (s.pos[0] - prima.pos[0]) * a,
      prima.pos[1] + (s.pos[1] - prima.pos[1]) * a,
      prima.pos[2] + (s.pos[2] - prima.pos[2]) * a);
    const q0 = new THREE.Quaternion(prima.q[1], prima.q[2], prima.q[3], prima.q[0]);
    const q1 = tmp.q.set(s.q[1], s.q[2], s.q[3], s.q[0]);
    q0.slerp(q1, a);
    const fermo = s.passo < s.fermoFino;
    aereo.gruppo.visible = !fermo;
    aereo.gruppo.position.copy(p);
    aereo.gruppo.quaternion.copy(q0);
    // fiamma del motore: più lunga col turbo
    const spinta = (s.vel - REGOLE.velFreno) / (REGOLE.velTurbo - REGOLE.velFreno);
    aereo.fiamma.scale.set(1, 1, 0.6 + Math.max(0, spinta) * 1.4 + Math.sin(tempo * 40) * 0.08);
    aereo.alettoni(s.bancata);

    const F = tmp.F.set(0, 0, -1).applyQuaternion(q0);
    const U = tmp.U.set(0, 1, 0).applyQuaternion(q0);

    // camera dietro l'aereo: segue con un attimo di ritardo, in virata si inclina meno dell'aereo
    const dietro = 24 + (s.vel - REGOLE.velCrociera) * 0.06;
    const voluta = tmp.v.copy(p).addScaledVector(F, -dietro).addScaledVector(U, 5.5).add({ x: 0, y: 2.5, z: 0 });
    if (!cam.pronta) { cam.pos.copy(voluta); cam.pronta = true; }
    const k = 1 - Math.exp(-dt * 7);
    if (!fermo) cam.pos.lerp(voluta, k);
    // mai dentro il terreno: se il suolo è vicino la camera sale e si accosta all'aereo
    const sotto = quotaSolida(s.terreno, cam.pos.x, cam.pos.z) + 4;
    if (cam.pos.y < sotto) cam.pos.y = sotto;
    camera.position.copy(cam.pos);
    const suVoluto = tmp.v.set(0, 1, 0).lerp(U, 0.4).normalize();
    cam.su.lerp(suVoluto, 1 - Math.exp(-dt * 5)).normalize();
    camera.up.copy(cam.su);
    camera.lookAt(tmp.mira.copy(p).addScaledVector(F, 40));

    // il sole e la sua ombra seguono l'aereo
    sole.target.position.copy(p);
    sole.position.copy(p).add({ x: -220, y: 300, z: 140 });

    // bersagli: girano piano; quelli colpiti spariscono con uno scoppio
    for (let i = 0; i < bersagli.length; i++) {
      const t = s.bersagli[i], m = bersagli[i];
      if (!t.vivo && m.visible) { m.visible = false; scoppi.lancia(m.position, '#ff6a3d'); }
      if (m.visible) { m.rotation.y = tempo * 0.6 + i; m.children[1].rotation.z = tempo * 1.4; }
    }

    // colpi
    let n = 0;
    for (const c of s.colpi) {
      if (n >= 64) break;
      tmp.m.lookAt(tmp.v.set(0, 0, 0), tmp.p.set(c.vx, c.vy, c.vz), tmp.U.set(0, 1, 0));
      tmp.m.setPosition(c.x, c.y, c.z);
      colpi.setMatrixAt(n++, tmp.m);
    }
    colpi.count = n;
    colpi.instanceMatrix.needsUpdate = true;

    scoppi.aggiorna(dt);
    renderer.render(scena, camera);
  }

  // punto dello schermo (0..1) dove finiscono i colpi, per il mirino; e direzione di un punto per le frecce
  function proietta(x, y, z) {
    const v = tmp.v.set(x, y, z).project(camera);
    const davanti = tmp.mira.set(x, y, z).sub(camera.position).dot(camera.getWorldDirection(tmp.R)) > 0;
    return { x: (v.x + 1) / 2, y: (1 - v.y) / 2, davanti };
  }

  function schianto(p) { scoppi.lancia(new THREE.Vector3(p[0], p[1], p[2]), '#ffb53d', 2.4); }

  function info() { return { chiamate: renderer.info.render.calls, triangoli: renderer.info.render.triangles }; }
  function pixel(dpr) { renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, dpr)); }

  // nuova partita sullo stesso terreno: i palloni tornano al loro posto
  function reimposta(partita) {
    partita.bersagli.forEach((t, i) => { bersagli[i].visible = true; bersagli[i].position.set(t.x, t.y, t.z); });
    cam.pronta = false;
  }

  return { misura, disegna, proietta, schianto, info, pixel, reimposta, renderer };
}

// ---- pezzi della scena ----

function creaCielo() {
  const g = new THREE.SphereGeometry(8000, 24, 12);
  const col = [];
  const pos = g.attributes.position;
  for (let i = 0; i < pos.count; i++) {
    const t = Math.max(0, pos.getY(i) / 8000);
    const c = CIELO_BASSO.clone().lerp(CIELO_ALTO, Math.pow(t, 0.55));
    col.push(c.r, c.g, c.b);
  }
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide, fog: false, depthWrite: false }));
  m.renderOrder = -1;
  m.onBeforeRender = (r, s, cam) => m.position.copy(cam.position);
  return m;
}

// colore del suolo secondo quota e pendenza
const C_SABBIA = new THREE.Color('#d8c48a'), C_ERBA = new THREE.Color('#6fae4c'), C_ERBA2 = new THREE.Color('#4f8a3b'),
  C_ROCCIA = new THREE.Color('#8a8172'), C_NEVE = new THREE.Color('#f4f7f8'), C_FONDO = new THREE.Color('#6d8f86');

function creaTerrenoMesh(t) {
  const n = t.n, h = t.h;
  // vertici non condivisi: ogni triangolo ha il suo colore pieno (facce piatte, look a poligoni bassi)
  const pos = new Float32Array(CELLE * CELLE * 6 * 3);
  const col = new Float32Array(CELLE * CELLE * 6 * 3);
  const c = new THREE.Color();
  const caso = rng(t.seme * 7 + 3);
  let k = 0;
  const v = (i, j) => [i * CELLA - META, h[j * n + i], j * CELLA - META];
  function tri(a, b, d) {
    const ym = (a[1] + b[1] + d[1]) / 3;
    // pendenza dal prodotto vettoriale
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], wx = d[0] - a[0], wy = d[1] - a[1], wz = d[2] - a[2];
    const nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx;
    const ripido = 1 - Math.abs(ny) / Math.hypot(nx, ny, nz);
    if (ym < LIVELLO_MARE - 2) c.copy(C_FONDO);
    else if (ym < 8) c.copy(C_SABBIA);
    else if (ym > 560 - ripido * 200) c.copy(C_NEVE);
    else if (ripido > 0.42 || ym > 430) c.copy(C_ROCCIA);
    else c.copy(C_ERBA).lerp(C_ERBA2, Math.min(1, ym / 300) * 0.8);
    const sfuma = 0.94 + caso() * 0.1;   // piccola variazione per faccia, solo estetica
    c.multiplyScalar(sfuma);
    for (const p of [a, b, d]) { pos[k] = p[0]; pos[k + 1] = p[1]; pos[k + 2] = p[2]; col[k] = c.r; col[k + 1] = c.g; col[k + 2] = c.b; k += 3; }
  }
  for (let j = 0; j < CELLE; j++) {
    for (let i = 0; i < CELLE; i++) {
      const p00 = v(i, j), p10 = v(i + 1, j), p01 = v(i, j + 1), p11 = v(i + 1, j + 1);
      // stessa diagonale di quotaSuolo(): da (i, j+1) a (i+1, j); ordine antiorario visto dall'alto
      tri(p00, p01, p10);
      tri(p11, p10, p01);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.computeVertexNormals();
  const mesh = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true }));
  mesh.receiveShadow = true;

  // acqua: un piano trasparente al livello del mare, grande oltre il confine
  const acqua = new THREE.Mesh(new THREE.PlaneGeometry(16000, 16000, 1, 1),
    new THREE.MeshPhongMaterial({ color: '#2f7fa8', transparent: true, opacity: 0.82, shininess: 90, specular: '#cfefff' }));
  acqua.rotation.x = -Math.PI / 2; acqua.position.y = LIVELLO_MARE;
  acqua.receiveShadow = true;
  return { mesh, acqua };
}

function creaAlberi(t, quanti) {
  const chioma = new THREE.ConeGeometry(5, 14, 6); chioma.translate(0, 11, 0);
  const tronco = new THREE.CylinderGeometry(0.8, 1, 5, 5); tronco.translate(0, 2.5, 0);
  const mC = new THREE.InstancedMesh(chioma, new THREE.MeshLambertMaterial({ color: '#3d7a3a', flatShading: true }), quanti);
  const mT = new THREE.InstancedMesh(tronco, new THREE.MeshLambertMaterial({ color: '#6b4a2e' }), quanti);
  const caso = rng(t.seme * 31 + 11);
  const m = new THREE.Matrix4(), qq = new THREE.Quaternion(), sc = new THREE.Vector3(), p = new THREE.Vector3(), asse = new THREE.Vector3(0, 1, 0);
  let n = 0, tentativi = 0;
  while (n < quanti && tentativi++ < quanti * 12) {
    // a gruppi: boschetti intorno a punti a caso
    const x = (caso() * 2 - 1) * (META - 300), z = (caso() * 2 - 1) * (META - 300);
    const y = quotaSolida(t, x, z);
    if (y < 10 || y > 380) continue;
    const vicino = quotaSolida(t, x + 20, z) - y, vicino2 = quotaSolida(t, x, z + 20) - y;
    if (Math.abs(vicino) > 12 || Math.abs(vicino2) > 12) continue;   // niente alberi sui pendii ripidi
    const g = 0.7 + caso() * 0.8;
    qq.setFromAxisAngle(asse, caso() * 6.28);
    m.compose(p.set(x, y - 1, z), qq, sc.set(g, g * (0.8 + caso() * 0.5), g));
    mC.setMatrixAt(n, m); mT.setMatrixAt(n, m);
    n++;
  }
  mC.count = mT.count = n;
  mC.castShadow = false;
  const gr = new THREE.Group(); gr.add(mC, mT);
  return gr;
}

function creaNuvole() {
  const g = new THREE.IcosahedronGeometry(1, 0);
  const quante = 70;
  const m = new THREE.InstancedMesh(g, new THREE.MeshLambertMaterial({ color: '#ffffff', emissive: '#a9b8c2', flatShading: true }), quante * 4);
  const caso = rng(9001);
  const mx = new THREE.Matrix4(), qq = new THREE.Quaternion(), sc = new THREE.Vector3(), p = new THREE.Vector3(), e = new THREE.Euler();
  let n = 0;
  for (let i = 0; i < quante; i++) {
    const cx = (caso() * 2 - 1) * 3400, cz = (caso() * 2 - 1) * 3400, cy = 950 + caso() * 450, r = 40 + caso() * 60;
    for (let k = 0; k < 4; k++) {
      e.set(caso() * 3, caso() * 3, caso() * 3); qq.setFromEuler(e);
      const s = r * (0.6 + caso() * 0.6);
      mx.compose(p.set(cx + (caso() - 0.5) * r * 2.2, cy + (caso() - 0.5) * r * 0.5, cz + (caso() - 0.5) * r * 1.4), qq, sc.set(s * 1.5, s * 0.55, s * 1.1));
      m.setMatrixAt(n++, mx);
    }
  }
  return m;
}

// l'aereo a forme base: fusoliera, ali a freccia, coda doppia, cabina, motore con fiamma
function creaAereo() {
  const gruppo = new THREE.Group();
  const corpo = new THREE.MeshLambertMaterial({ color: '#e9e3d2', flatShading: true });
  const accento = new THREE.MeshLambertMaterial({ color: '#f0a020', flatShading: true });
  const scuro = new THREE.MeshLambertMaterial({ color: '#2b3a44', flatShading: true });
  const vetro = new THREE.MeshPhongMaterial({ color: '#163447', shininess: 120, specular: '#9fe6ff', flatShading: true });

  // fusoliera: cilindro a 8 facce lungo z, muso a punta verso −z
  const fus = new THREE.Mesh(new THREE.CylinderGeometry(0.85, 1.05, 9, 8), corpo);
  fus.rotation.x = Math.PI / 2;
  const muso = new THREE.Mesh(new THREE.ConeGeometry(0.85, 3.4, 8), corpo);
  muso.rotation.x = -Math.PI / 2; muso.position.z = -6.2;
  const punta = new THREE.Mesh(new THREE.ConeGeometry(0.3, 1.0, 8), accento);
  punta.rotation.x = -Math.PI / 2; punta.position.z = -8.1;
  const cabina = new THREE.Mesh(new THREE.SphereGeometry(0.75, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2), vetro);
  cabina.scale.set(0.9, 0.9, 2.6); cabina.position.set(0, 0.55, -2.6);

  // ali a freccia (forma piatta estrusa)
  const sagoma = new THREE.Shape();
  sagoma.moveTo(0, -1.8); sagoma.lineTo(6.4, 1.8); sagoma.lineTo(6.4, 2.9); sagoma.lineTo(0, 2.8); sagoma.lineTo(0, -1.8);
  const alaG = new THREE.ExtrudeGeometry(sagoma, { depth: 0.22, bevelEnabled: false });
  alaG.rotateX(Math.PI / 2); alaG.translate(0, 0.11, 0);
  const alaD = new THREE.Mesh(alaG, corpo); alaD.position.set(0.6, -0.15, 0);
  const alaS = new THREE.Mesh(alaG, corpo); alaS.scale.x = -1; alaS.position.set(-0.6, -0.15, 0);
  // estremità colorate
  const puntaAla = new THREE.BoxGeometry(0.35, 0.3, 1.2);
  const pD = new THREE.Mesh(puntaAla, accento); pD.position.set(7.0, -0.05, 2.35);
  const pS = new THREE.Mesh(puntaAla, accento); pS.position.set(-7.0, -0.05, 2.35);
  // alettoni: si muovono con l'inclinazione (solo effetto)
  const alet = new THREE.BoxGeometry(2.6, 0.12, 0.6); alet.translate(0, 0, 0.3);
  const aD = new THREE.Mesh(alet, accento); aD.position.set(4.4, -0.05, 2.75);
  const aS = new THREE.Mesh(alet, accento); aS.position.set(-4.4, -0.05, 2.75);

  // piani di coda e derive
  const coda = new THREE.Shape(); coda.moveTo(0, 0); coda.lineTo(2.6, 1.3); coda.lineTo(2.6, 2.1); coda.lineTo(0, 2.0); coda.lineTo(0, 0);
  const codaG = new THREE.ExtrudeGeometry(coda, { depth: 0.16, bevelEnabled: false }); codaG.rotateX(Math.PI / 2);
  const cD = new THREE.Mesh(codaG, corpo); cD.position.set(0.5, 0, 3.0);
  const cS = new THREE.Mesh(codaG, corpo); cS.scale.x = -1; cS.position.set(-0.5, 0, 3.0);
  const deriva = new THREE.Shape(); deriva.moveTo(0, 0); deriva.lineTo(2.4, 0); deriva.lineTo(3.0, 2.6); deriva.lineTo(2.1, 2.6); deriva.lineTo(0, 0);
  const derG = new THREE.ExtrudeGeometry(deriva, { depth: 0.16, bevelEnabled: false }); derG.rotateY(-Math.PI / 2);
  const dD = new THREE.Mesh(derG, accento); dD.position.set(0.55, 0.5, 2.6); dD.rotation.z = -0.28;
  const dS = new THREE.Mesh(derG, accento); dS.position.set(-0.55, 0.5, 2.6); dS.rotation.z = 0.28;

  // prese d'aria e ugello
  const presa = new THREE.BoxGeometry(0.6, 0.8, 3);
  const prD = new THREE.Mesh(presa, scuro); prD.position.set(1.0, -0.2, -0.6);
  const prS = new THREE.Mesh(presa, scuro); prS.position.set(-1.0, -0.2, -0.6);
  const ugello = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.6, 0.9, 8, 1, true), scuro);
  ugello.rotation.x = Math.PI / 2; ugello.position.z = 4.9;
  const fiamma = new THREE.Mesh(new THREE.ConeGeometry(0.55, 3.2, 8), new THREE.MeshBasicMaterial({ color: '#ffd36b', transparent: true, opacity: 0.85, fog: false }));
  fiamma.geometry.rotateX(Math.PI / 2); fiamma.geometry.translate(0, 0, 1.6);
  fiamma.position.z = 5.2;

  gruppo.add(fus, muso, punta, cabina, alaD, alaS, pD, pS, aD, aS, cD, cS, dD, dS, prD, prS, ugello, fiamma);
  const alettoni = b => { aD.rotation.x = b * 0.5; aS.rotation.x = -b * 0.5; };
  return { gruppo, fiamma, alettoni };
}

// pallone-bersaglio: sfera a facce con un anello che gira, ben visibile da lontano
function creaPallone() {
  const g = new THREE.Group();
  const palla = new THREE.Mesh(new THREE.IcosahedronGeometry(REGOLE.raggioBersaglio * 0.8, 1),
    new THREE.MeshLambertMaterial({ color: '#e8452f', flatShading: true, emissive: '#5a0d05' }));
  const anello = new THREE.Mesh(new THREE.TorusGeometry(REGOLE.raggioBersaglio * 1.25, 0.7, 4, 18),
    new THREE.MeshBasicMaterial({ color: '#fff4c2' }));
  const filo = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 30, 4), new THREE.MeshBasicMaterial({ color: '#333' }));
  filo.position.y = -REGOLE.raggioBersaglio * 0.8 - 15;
  g.add(palla, anello, filo);
  return g;
}

// scoppi: piccoli pezzi che volano via e svaniscono
function creaScoppi(scena) {
  const MAX = 160;
  const geo = new THREE.TetrahedronGeometry(1.4, 0);
  const mat = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 1, fog: false });
  const mesh = new THREE.InstancedMesh(geo, mat, MAX);
  mesh.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(MAX * 3), 3);
  mesh.count = 0; mesh.frustumCulled = false;
  scena.add(mesh);
  const pezzi = [];
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), e = new THREE.Euler(), c = new THREE.Color();
  function lancia(p, colore, grande = 1) {
    for (let i = 0; i < 26 * grande && pezzi.length < MAX; i++) {
      const d = new THREE.Vector3(Math.random() - 0.5, Math.random() - 0.3, Math.random() - 0.5).normalize().multiplyScalar(20 + Math.random() * 40 * grande);
      pezzi.push({ p: p.clone(), v: d, vita: 0.8 + Math.random() * 0.6, t: 0, r: Math.random() * 6, col: i % 3 ? colore : '#fff3c4', g: grande });
    }
  }
  function aggiorna(dt) {
    let n = 0;
    for (let i = pezzi.length - 1; i >= 0; i--) {
      const k = pezzi[i];
      k.t += dt;
      if (k.t > k.vita) { pezzi.splice(i, 1); continue; }
      k.v.y -= 25 * dt; k.p.addScaledVector(k.v, dt); k.r += dt * 8;
      const f = 1 - k.t / k.vita;
      e.set(k.r, k.r * 0.7, 0); q.setFromEuler(e);
      m.compose(k.p, q, s.setScalar((0.6 + f) * k.g));
      mesh.setMatrixAt(n, m); mesh.setColorAt(n, c.set(k.col).multiplyScalar(0.5 + f * 0.5));
      n++;
    }
    mesh.count = n;
    mesh.instanceMatrix.needsUpdate = true;
    if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
  }
  return { lancia, aggiorna };
}

export { assi };

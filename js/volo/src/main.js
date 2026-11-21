// Aurora Squadron 3D — pagina di prova del volo (Fase 1).
//
// Ciclo di gioco a passo fisso: la simulazione avanza sempre di 1/60 s per passo, quanti passi servono per stare al
// passo col tempo vero; la grafica disegna a ogni fotogramma interpolando tra gli ultimi due passi.
// Ogni comando dato alla simulazione viene registrato: "Replay last flight" rigioca il volo da zero e controlla che
// arrivi esattamente allo stesso stato (la stessa prova che farà il server per la classifica).

import './stile.css';
import { nuovaPartita, passo, assi, improntaStato, PASSO, HZ, REGOLE } from './sim/volo.js';
import { creaScena, QUALITA } from './scena.js';
import { creaComandi } from './comandi.js';
import { nuovoRegistro, annota, lettore, salva, carica } from './registro.js';
import { creaSuoni } from './suoni.js';

const SEME = 1;   // tutti volano sulla stessa valle: serve per confrontare i tempi
const $ = id => document.getElementById(id);
const parametri = new URLSearchParams(location.search);
const telefono = matchMedia('(pointer: coarse)').matches;
const DEBUG = parametri.has('debug');

// ---- preferenze (solo comodità di questo dispositivo) ----
const leggiPref = () => { try { return JSON.parse(localStorage.getItem('aurora-volo:pref') || '{}'); } catch { return {}; } };
const scriviPref = p => { try { localStorage.setItem('aurora-volo:pref', JSON.stringify(p)); } catch { /* niente */ } };
const pref = leggiPref();
let qualita = parametri.get('q') || pref.qualita || (telefono ? 'media' : 'alta');
if (!QUALITA[qualita]) qualita = 'media';

// ---- comandi ----
const comandi = creaComandi({
  superficie: $('superficie'), stick: $('stick'), pomello: $('pomello'),
  tasti: { FUOCO: $('t-fuoco'), TURBO: $('t-turbo'), FRENO: $('t-freno') },
});
const opz = comandi.stato.opzioni;
opz.facile = pref.facile ?? true;
opz.autofuoco = pref.autofuoco ?? telefono;
opz.inverti = pref.inverti ?? false;
$('o-facile').checked = opz.facile; $('o-autofuoco').checked = opz.autofuoco; $('o-inverti').checked = opz.inverti;
$('o-qualita').value = qualita;
for (const [id, chiave] of [['o-facile', 'facile'], ['o-autofuoco', 'autofuoco'], ['o-inverti', 'inverti']]) {
  $(id).addEventListener('change', e => { opz[chiave] = e.target.checked; scriviPref({ ...leggiPref(), [chiave]: e.target.checked }); });
}
$('o-qualita').addEventListener('change', e => {
  scriviPref({ ...leggiPref(), qualita: e.target.value });
  // il livello di qualità cambia il disegno da zero: si ricarica la pagina (il volo in corso riparte)
  const u = new URL(location.href); u.searchParams.delete('q'); location.replace(u);
});

$('aiuto').innerHTML = telefono
  ? '<li><b>Left thumb</b>: touch anywhere on the left, a stick appears. Up/down to climb and dive, left/right to turn.</li><li><b>Right thumb</b>: FIRE, BOOST and BRAKE.</li>'
  : '<li><b>Mouse</b>: the plane follows the pointer. Click to fire.</li><li><b>Keyboard</b>: arrows or WASD, Space fire, Shift boost, Q brake, Esc pause.</li><li><b>Gamepad</b>: left stick, A or RB fire, RT boost, LT brake.</li>';

// ---- scena e partita ----
let partita = nuovaPartita(SEME);
let scena;
try {
  scena = creaScena($('mondo'), partita, qualita);
} catch (err) {
  $('intro').textContent = 'This device could not start 3D graphics (WebGL). The classic game still works.';
  $('vai').hidden = true;
  throw err;
}
const suoni = creaSuoni();

let modo = 'menu';              // 'menu' | 'volo' | 'pausa' | 'fine'
let rivedendo = null;           // lettore dei comandi durante il replay
let registro = null;
let salvato = carica();
const prima = { pos: [0, 0, 0], q: [1, 0, 0, 0] };
let accumulo = 0, ultimo = 0, tempo = 0;
let lento = 0, dprAttuale = QUALITA[qualita].dpr;
let ultimoComando = { sx: 0, sy: 0, b: 0 };

function misura() { scena.misura(window.innerWidth, window.innerHeight); $('ruota').hidden = !(telefono && window.innerHeight > window.innerWidth && modo === 'volo'); }
window.addEventListener('resize', misura);
misura();

function copiaPrima() { prima.pos[0] = partita.pos[0]; prima.pos[1] = partita.pos[1]; prima.pos[2] = partita.pos[2]; prima.q[0] = partita.q[0]; prima.q[1] = partita.q[1]; prima.q[2] = partita.q[2]; prima.q[3] = partita.q[3]; }

// un volo interrotto a metà (dalla pausa) si tiene comunque, così si può rivedere
function salvaInterrotto() {
  if (registro && !rivedendo && registro.passi > 0 && modo === 'pausa') {
    registro.impronta = improntaStato(partita);
    salva(registro); salvato = registro;
  }
  registro = null;
}

let confronto = null;   // l'impronta che il replay deve ritrovare
function nuovoVolo(replay) {
  salvaInterrotto();
  confronto = replay ? replay.impronta : null;
  partita = nuovaPartita(SEME);
  scena.reimposta(partita);
  copiaPrima();
  registro = replay ? null : nuovoRegistro(SEME);
  rivedendo = replay ? lettore(replay) : null;
  accumulo = 0;
  mostra('volo');
}

function mostra(m) {
  modo = m;
  const inVolo = m === 'volo';
  $('schermo').hidden = inVolo;
  $('hud').hidden = m === 'menu';
  $('pulsanti').hidden = !(inVolo && telefono && !rivedendo);
  if (!inVolo) { $('stick').hidden = true; suoni.ferma(); }
  document.body.classList.toggle('in-volo', inVolo);
  $('riprendi').hidden = m !== 'pausa';
  $('vai').textContent = m === 'pausa' ? 'RESTART' : m === 'fine' ? 'FLY AGAIN' : 'FLY';
  $('rivedi').hidden = !(salvato && m !== 'volo');
  misura();
}

function vai() {
  suoni.avvia();
  if (telefono) {
    document.documentElement.requestFullscreen?.({ navigationUI: 'hide' }).then(() => screen.orientation?.lock?.('landscape')).catch(() => {});
  }
  $('esito').hidden = true;
  nuovoVolo(null);
}
$('vai').addEventListener('click', vai);
$('riprendi').addEventListener('click', () => { suoni.avvia(); mostra('volo'); });
$('rivedi').addEventListener('click', () => { salvaInterrotto(); if (!salvato) return; suoni.avvia(); $('esito').hidden = true; nuovoVolo(salvato); });
$('pausa').addEventListener('click', () => { if (modo === 'volo') mostra('pausa'); });
window.addEventListener('keydown', e => {
  if ((e.code === 'Escape' || e.code === 'KeyP') && modo === 'volo') mostra('pausa');
  else if (e.code === 'Escape' && modo === 'pausa') mostra('volo');
  else if (e.code === 'Enter' && modo !== 'volo') vai();
});
document.addEventListener('visibilitychange', () => { if (document.hidden && modo === 'volo') mostra('pausa'); });

// ---- fine del volo (tutti i bersagli presi, o replay finito) ----
function fineVolo() {
  const imp = improntaStato(partita);
  let testo;
  if (rivedendo) {
    const uguale = confronto === imp;
    testo = uguale
      ? `Replay matches the original flight exactly (check ${imp}).`
      : `Replay ended in a different state: ${imp} instead of ${confronto}. Please tell Claude.`;
    console.info('[volo] replay', { atteso: confronto, ottenuto: imp, passi: partita.passo });
  } else {
    registro.impronta = imp;
    registro.risultato = { passi: partita.passo, centrati: partita.centrati, schianti: partita.schianti };
    salva(registro); salvato = registro;
    const t = formatoTempo(partita.passo);
    testo = partita.finitoAl >= 0
      ? `All ${partita.bersagli.length} targets down in ${t}. Crashes: ${partita.schianti}.`
      : `${partita.centrati} of ${partita.bersagli.length} targets in ${t}. Crashes: ${partita.schianti}.`;
  }
  rivedendo = null;
  $('esito').textContent = testo; $('esito').hidden = false;
  mostra('fine');
}

const formatoTempo = passi => { const s = passi / HZ, m = Math.floor(s / 60); return `${m}:${(s - m * 60).toFixed(1).padStart(4, '0')}`; };

// ---- ciclo ----
function ciclo(ora) {
  requestAnimationFrame(ciclo);
  const dt = Math.min(0.1, (ora - ultimo) / 1000 || 0); ultimo = ora; tempo += dt;

  if (modo === 'volo') {
    accumulo = Math.min(accumulo + dt, PASSO * 8);
    // il comando si legge una volta per fotogramma e vale per i passi di questo fotogramma
    const cmd = rivedendo ? null : comandi.leggi();
    while (accumulo >= PASSO) {
      copiaPrima();
      const c = rivedendo ? rivedendo() : cmd;
      if (!c) { fineVolo(); break; }
      if (registro) annota(registro, c);
      ultimoComando = c;
      passo(partita, c);
      accumulo -= PASSO;
      if (partita.finitoAl >= 0 && !rivedendo) { fineVolo(); break; }
    }
    // qualità che scende da sola se il telefono fatica
    if (dt > 0.024) lento += dt; else lento = Math.max(0, lento - dt * 0.5);
    if (lento > 3 && dprAttuale > 0.75) { dprAttuale = Math.max(0.75, dprAttuale - 0.25); scena.pixel(dprAttuale); misura(); lento = 0; }
  }
  consumaEventi();
  const a = modo === 'volo' ? accumulo / PASSO : 1;
  scena.disegna(partita, prima, a, dt, tempo);
  aggiornaHud();
}

function consumaEventi() {
  for (const e of partita.eventi) {
    if (e === 'sparo') suoni.sparo();
    else if (e === 'centro') { suoni.centro(); comandi.vibra(0.6, 120); }
    else if (e === 'schianto') { suoni.schianto(); scena.schianto(partita.pos); comandi.vibra(1, 400); }
  }
  partita.eventi.length = 0;
  const spinta = (partita.vel - REGOLE.velMin) / (REGOLE.velMax - REGOLE.velMin);
  suoni.motore(spinta, modo === 'volo' && partita.passo >= partita.fermoFino);
}

// ---- HUD ----
const hud = { bersagli: $('h-bersagli'), tempo: $('h-tempo'), vel: $('h-vel'), quota: $('h-quota'), mirino: $('mirino'), freccia: $('freccia'), frecciaD: $('freccia-d'), avviso: $('avviso'), debug: $('debug') };
const scritti = {};
const scrivi = (k, v) => { if (scritti[k] !== v) { scritti[k] = v; hud[k].textContent = v; } };
let fps = 60;

function aggiornaHud() {
  if (modo === 'menu') return;
  const s = partita;
  scrivi('bersagli', `${s.centrati}/${s.bersagli.length}`);
  scrivi('tempo', formatoTempo(s.passo));
  scrivi('vel', String(Math.round(s.vel * 3.6)));
  scrivi('quota', String(Math.max(0, Math.round(s.pos[1] - s.suolo))));
  const { F } = assi(s);
  const w = window.innerWidth, h = window.innerHeight;

  // mirino: dove vanno i colpi, 300 m davanti
  const m = scena.proietta(s.pos[0] + F[0] * 300, s.pos[1] + F[1] * 300, s.pos[2] + F[2] * 300);
  hud.mirino.style.left = `${m.x * w}px`; hud.mirino.style.top = `${m.y * h}px`;

  // freccia verso il pallone più vicino, quando non si vede
  let vicino = null, dv = Infinity, inMira = false;
  for (const t of s.bersagli) {
    if (!t.vivo) continue;
    const dx = t.x - s.pos[0], dy = t.y - s.pos[1], dz = t.z - s.pos[2], d = Math.hypot(dx, dy, dz);
    if (d < dv) { dv = d; vicino = t; }
    if (d < 650 && (dx * F[0] + dy * F[1] + dz * F[2]) / d > 0.985) inMira = true;
  }
  hud.mirino.classList.toggle('preso', inMira);
  if (vicino) {
    const p = scena.proietta(vicino.x, vicino.y, vicino.z);
    const dentro = p.davanti && p.x > 0.04 && p.x < 0.96 && p.y > 0.06 && p.y < 0.94;
    if (dentro) hud.freccia.hidden = true;
    else {
      // direzione dal centro dello schermo; se il pallone è dietro si capovolge
      let vx = (p.x - 0.5) * w, vy = (p.y - 0.5) * h;
      if (!p.davanti) { vx = -vx; vy = -vy; if (Math.abs(vx) + Math.abs(vy) < 1) vy = h; }
      const ang = Math.atan2(vy, vx);
      const mx = w / 2 - 44, my = h / 2 - 54;
      const k = Math.min(mx / Math.abs(Math.cos(ang) || 1e-6), my / Math.abs(Math.sin(ang) || 1e-6));
      hud.freccia.hidden = false;
      hud.freccia.style.transform = `translate(${w / 2 + Math.cos(ang) * k}px, ${h / 2 + Math.sin(ang) * k}px)`;
      hud.freccia.firstElementChild.style.transform = `rotate(${ang}rad)`;
      scrivi('frecciaD', `${Math.round(dv)} m`);
    }
  } else hud.freccia.hidden = true;

  const facile = (ultimoComando.b & 8) !== 0;
  const avviso = s.passo < s.fermoFino ? 'CRASHED' : s.avvisoConfine ? 'TURN BACK' : (s.avvisoSuolo && !facile) ? 'PULL UP' : rivedendo ? '' : '';
  hud.avviso.hidden = !avviso; if (avviso) scrivi('avviso', avviso);

  if (DEBUG) {
    hud.debug.hidden = false;
    fps += ((1 / Math.max(1e-3, ultimoDt())) - fps) * 0.05;
    const i = scena.info();
    scrivi('debug', `${fps.toFixed(0)} fps  dpr ${dprAttuale}  ${qualita}\ncalls ${i.chiamate}  tris ${(i.triangoli / 1000).toFixed(0)}k\nstep ${s.passo}  ${improntaStato(s)}\ncmd ${ultimoComando.sx} ${ultimoComando.sy} ${ultimoComando.b}  ${comandi.stato.dispositivo}${rivedendo ? '  REPLAY' : ''}`);
  }
}
let _ultimoOra = performance.now(), _dt = 1 / 60;
function ultimoDt() { const o = performance.now(); _dt = (o - _ultimoOra) / 1000; _ultimoOra = o; return _dt; }

mostra('menu');
requestAnimationFrame(t => { ultimo = t; ciclo(t); });

// per le prove automatiche (Playwright): niente di questo cambia il gioco
window.__volo = {
  partita: () => partita, modo: () => modo, registro: () => registro, salvato: () => salvato,
  impronta: () => improntaStato(partita), info: () => scena.info(), comandi,
};

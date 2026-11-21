// Aurora Squadron 3D — comandi: telefono, mouse e tastiera, gamepad.
//
// Ogni dispositivo viene ridotto allo stesso "comando" di numeri interi che la simulazione riceve a ogni passo
// (sx, sy da −100 a 100, b a bit). Solo questi numeri entrano nella registrazione: quello che succede qui dentro
// (curve, zone morte, arrotondamenti) può usare tutta la matematica che vuole, perché non viene rigiocato.

import { TASTO } from './sim/volo.js';

const RAGGIO_STICK = 64;     // px: spostamento del pollice per avere lo stick pieno
const ZONA_MORTA = 0.06;

export function creaComandi({ superficie, stick, pomello, tasti }) {
  const stato = {
    dispositivo: 'nessuno',      // 'tocco' | 'mouse' | 'tastiera' | 'gamepad'
    opzioni: { facile: true, inverti: false, autofuoco: true },
    tocco: { id: null, ox: 0, oy: 0, x: 0, y: 0 },
    mouse: { attivo: false, x: 0, y: 0, fuoco: false },
    premuti: new Set(),          // tasti della tastiera
    bottoni: { FUOCO: new Set(), TURBO: new Set(), FRENO: new Set() },   // dita sui pulsanti a schermo
    gamepad: null,
    vibra: null,
  };

  // ---- tocco: lo stick compare dove si appoggia il pollice (metà sinistra dello schermo) ----
  superficie.addEventListener('pointerdown', e => {
    if (e.pointerType === 'mouse') {
      stato.dispositivo = 'mouse'; stato.mouse.attivo = true;
      if (e.button === 0) stato.mouse.fuoco = true;
      return;
    }
    stato.dispositivo = 'tocco';
    if (stato.tocco.id !== null) return;
    if (e.clientX > window.innerWidth * 0.6) return;   // la parte destra è dei pulsanti
    const t = stato.tocco;
    t.id = e.pointerId; t.ox = t.x = e.clientX; t.oy = t.y = e.clientY;
    stick.style.transform = `translate(${t.ox}px, ${t.oy}px)`;
    pomello.style.transform = 'translate(0px, 0px)';
    stick.hidden = false;
    try { superficie.setPointerCapture(e.pointerId); } catch { /* dito già sollevato */ }
  });
  superficie.addEventListener('pointermove', e => {
    if (e.pointerType === 'mouse') {
      stato.mouse.x = e.clientX; stato.mouse.y = e.clientY;
      if (stato.dispositivo !== 'gamepad' || Math.abs(e.movementX) + Math.abs(e.movementY) > 4) { stato.dispositivo = 'mouse'; stato.mouse.attivo = true; }
      return;
    }
    const t = stato.tocco;
    if (e.pointerId !== t.id) return;
    t.x = e.clientX; t.y = e.clientY;
    // se il pollice va oltre il raggio, lo stick lo segue (così non si "perde" il centro)
    let dx = t.x - t.ox, dy = t.y - t.oy;
    const d = Math.hypot(dx, dy), max = RAGGIO_STICK * 1.25;
    if (d > max) { t.ox += dx * (1 - max / d); t.oy += dy * (1 - max / d); dx = t.x - t.ox; dy = t.y - t.oy; stick.style.transform = `translate(${t.ox}px, ${t.oy}px)`; }
    const k = Math.min(1, RAGGIO_STICK / Math.max(1, Math.hypot(dx, dy)));
    pomello.style.transform = `translate(${dx * k}px, ${dy * k}px)`;
  });
  const lascia = e => {
    if (e.pointerType === 'mouse') { if (e.button === 0) stato.mouse.fuoco = false; return; }
    if (e.pointerId !== stato.tocco.id) return;
    stato.tocco.id = null; stick.hidden = true;
  };
  superficie.addEventListener('pointerup', lascia);
  superficie.addEventListener('pointercancel', lascia);
  superficie.addEventListener('contextmenu', e => e.preventDefault());

  // ---- pulsanti a schermo (destra): ogni dito si conta a parte, così si può tenere turbo e fuoco insieme ----
  for (const [nome, el] of Object.entries(tasti)) {
    const insieme = stato.bottoni[nome];
    el.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); insieme.add(e.pointerId); el.classList.add('premuto'); try { el.setPointerCapture(e.pointerId); } catch { /* dito già sollevato */ } if (e.pointerType !== 'mouse') stato.dispositivo = 'tocco'; });
    const via = e => { insieme.delete(e.pointerId); if (!insieme.size) el.classList.remove('premuto'); };
    el.addEventListener('pointerup', via);
    el.addEventListener('pointercancel', via);
    el.addEventListener('lostpointercapture', via);
  }

  // ---- tastiera ----
  window.addEventListener('keydown', e => {
    if (e.repeat) return;
    stato.premuti.add(e.code);
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyW', 'KeyA', 'KeyS', 'KeyD'].includes(e.code)) stato.dispositivo = 'tastiera';
    if (e.code === 'Space' || e.code.startsWith('Arrow')) e.preventDefault();
  });
  window.addEventListener('keyup', e => stato.premuti.delete(e.code));
  window.addEventListener('blur', () => { stato.premuti.clear(); stato.mouse.fuoco = false; for (const s of Object.values(stato.bottoni)) s.clear(); });

  // ---- lettura del comando per il passo corrente ----
  function leggi() {
    let sx = 0, sy = 0, fuoco = false, turbo = false, freno = false;
    const k = stato.premuti;

    // gamepad (il primo collegato)
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    let gp = null;
    for (const p of pads) if (p && p.connected) { gp = p; break; }
    stato.gamepad = gp;
    if (gp) {
      const ax = curva(gp.axes[0] || 0), ay = curva(gp.axes[1] || 0);
      const tasto = i => !!(gp.buttons[i] && (gp.buttons[i].pressed || gp.buttons[i].value > 0.4));
      if (ax || ay || tasto(0) || tasto(5) || tasto(6) || tasto(7)) stato.dispositivo = 'gamepad';
      if (stato.dispositivo === 'gamepad') {
        sx = ax;
        sy = ay;                               // classico dei giochi di volo: stick avanti = picchiata
        fuoco = tasto(0) || tasto(5);
        turbo = tasto(7); freno = tasto(6);
      }
    }

    if (stato.dispositivo === 'tocco') {
      const t = stato.tocco;
      if (t.id !== null) {
        sx = curva(clamp((t.x - t.ox) / RAGGIO_STICK, -1, 1));
        sy = curva(clamp(-(t.y - t.oy) / RAGGIO_STICK, -1, 1));   // pollice in su = cabrata
      }
    } else if (stato.dispositivo === 'mouse' && stato.mouse.attivo) {
      // l'aereo segue il puntatore: la distanza dal centro dello schermo è lo stick
      const w = window.innerWidth, h = window.innerHeight, r = Math.min(w, h) * 0.32;
      sx = curva(clamp((stato.mouse.x - w / 2) / r, -1, 1));
      sy = curva(clamp(-(stato.mouse.y - h / 2) / r, -1, 1));
      fuoco = stato.mouse.fuoco;
    }
    // la tastiera si somma a tutto (frecce o WASD)
    const kx = (k.has('ArrowRight') || k.has('KeyD') ? 1 : 0) - (k.has('ArrowLeft') || k.has('KeyA') ? 1 : 0);
    const ky = (k.has('ArrowUp') || k.has('KeyW') ? 1 : 0) - (k.has('ArrowDown') || k.has('KeyS') ? 1 : 0);
    if (kx) sx = kx;
    if (ky) sy = ky;
    if (k.has('Space') || k.has('KeyJ')) fuoco = true;
    if (k.has('ShiftLeft') || k.has('ShiftRight') || k.has('KeyK')) turbo = true;
    if (k.has('ControlLeft') || k.has('KeyQ') || k.has('KeyL')) freno = true;

    if (stato.bottoni.FUOCO.size) fuoco = true;
    if (stato.bottoni.TURBO.size) turbo = true;
    if (stato.bottoni.FRENO.size) freno = true;

    if (stato.opzioni.inverti) sy = -sy;
    let b = 0;
    if (fuoco) b |= TASTO.FUOCO;
    if (turbo) b |= TASTO.TURBO;
    if (freno && !turbo) b |= TASTO.FRENO;
    if (stato.opzioni.facile) b |= TASTO.FACILE;
    if (stato.opzioni.autofuoco) b |= TASTO.AUTOFUOCO;
    return { sx: Math.round(sx * 100), sy: Math.round(sy * 100), b };
  }

  // vibrazione (gamepad o telefono), solo come effetto: non entra nella simulazione
  function vibra(forte, ms) {
    const gp = stato.gamepad;
    if (stato.dispositivo === 'gamepad' && gp && gp.vibrationActuator) {
      gp.vibrationActuator.playEffect?.('dual-rumble', { duration: ms, strongMagnitude: forte, weakMagnitude: forte * 0.6 }).catch(() => {});
    } else if (stato.dispositivo === 'tocco' && navigator.vibrate) {
      try { navigator.vibrate(Math.round(ms * forte)); } catch { /* alcuni browser non lo permettono */ }
    }
  }

  return { stato, leggi, vibra };
}

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
// zona morta e curva: più fine vicino al centro, piena ai bordi
function curva(v) {
  const a = Math.abs(v);
  if (a < ZONA_MORTA) return 0;
  const t = (a - ZONA_MORTA) / (1 - ZONA_MORTA);
  return Math.sign(v) * (0.35 * t + 0.65 * t * t);
}

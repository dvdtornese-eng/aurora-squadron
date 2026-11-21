// Aurora Squadron 3D — pochi suoni fatti in codice (motore, colpi, scoppi). Il vero audio arriva nella Fase 5.

export function creaSuoni() {
  let ctx = null, motore = null, filtro = null, volume = null, rumore = null;

  function avvia() {
    if (ctx) { ctx.resume?.(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    ctx = new AC();
    volume = ctx.createGain(); volume.gain.value = 0.0; volume.connect(ctx.destination);
    filtro = ctx.createBiquadFilter(); filtro.type = 'lowpass'; filtro.frequency.value = 500; filtro.connect(volume);
    motore = ctx.createOscillator(); motore.type = 'sawtooth'; motore.frequency.value = 70; motore.connect(filtro); motore.start();
    // rumore bianco riusato per spari e scoppi
    const n = ctx.sampleRate * 0.5, buf = ctx.createBuffer(1, n, ctx.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
    rumore = buf;
  }

  function colpo(durata, freq, forza) {
    if (!ctx || !rumore) return;
    const s = ctx.createBufferSource(); s.buffer = rumore;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = 0.8;
    const g = ctx.createGain(); const t = ctx.currentTime;
    g.gain.setValueAtTime(forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
    s.connect(f); f.connect(g); g.connect(ctx.destination);
    s.start(t, Math.random() * 0.3, durata + 0.05);
  }

  return {
    avvia,
    // spinta 0..1: il motore sale di tono con la velocità
    motore(spinta, acceso) {
      if (!ctx) return;
      const t = ctx.currentTime;
      motore.frequency.setTargetAtTime(60 + spinta * 70, t, 0.15);
      filtro.frequency.setTargetAtTime(380 + spinta * 900, t, 0.15);
      volume.gain.setTargetAtTime(acceso ? 0.05 + spinta * 0.035 : 0, t, 0.1);
    },
    sparo: () => colpo(0.06, 2400, 0.12),
    centro: () => colpo(0.45, 700, 0.5),
    schianto: () => colpo(0.9, 220, 0.8),
    ferma() { if (ctx) volume.gain.setTargetAtTime(0, ctx.currentTime, 0.05); },
  };
}

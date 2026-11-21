// Aurora Squadron 3D — registrazione dei comandi, per rivedere un volo e (in futuro) farlo verificare dal server.
//
// Un volo è: versione delle regole + seme + un comando per ogni passo. I comandi uguali di fila si scrivono una volta
// con il numero di ripetizioni, così un minuto di volo pesa pochi kilobyte.

export const VERSIONE_REGOLE = 1;

export function nuovoRegistro(seme) {
  return { v: VERSIONE_REGOLE, seme, righe: [], passi: 0, impronta: null };
}

export function annota(reg, c) {
  const u = reg.righe[reg.righe.length - 1];
  if (u && u[0] === c.sx && u[1] === c.sy && u[2] === c.b) u[3]++;
  else reg.righe.push([c.sx, c.sy, c.b, 1]);
  reg.passi++;
}

// lettore: restituisce un comando per passo, nell'ordine
export function lettore(reg) {
  let r = 0, n = 0;
  return () => {
    const riga = reg.righe[r];
    if (!riga) return null;
    const c = { sx: riga[0], sy: riga[1], b: riga[2] };
    if (++n >= riga[3]) { r++; n = 0; }
    return c;
  };
}

const CHIAVE = 'aurora-volo:ultimo';
export function salva(reg) {
  try { localStorage.setItem(CHIAVE, JSON.stringify(reg)); } catch { /* memoria piena o privata: pazienza */ }
}
export function carica() {
  try {
    const r = JSON.parse(localStorage.getItem(CHIAVE) || 'null');
    return r && r.v === VERSIONE_REGOLE && Array.isArray(r.righe) ? r : null;
  } catch { return null; }
}

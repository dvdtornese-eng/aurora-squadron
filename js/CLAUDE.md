# Aurora Squadron, edizione JavaScript

> Il gioco 2D si sviluppa in `../godot/`. Questa cartella resta com'è, come riferimento: qui solo correzioni. Il vincolo
> «non migrare motore o renderer» vale per questa versione JavaScript, non per quella nuova.

Prima di intervenire leggere `LEGGIMI.md`.

## Vincoli non negoziabili

- Questa cartella è **Aurora Squadron**, non Aurora Pacifico.
- Mantenere gameplay e presentazione 2D; non migrare motore o renderer.
- Il gioco 3D Aurora Pacific sta in un altro repository: qui non c'è.
- Non creare login/password separati: usare l'autenticazione Tornil same-origin.
- Non inventare endpoint di registrazione, login o salvataggio: verificarli nel codice del portale.
- Non cambiare fisica, collisioni, HP, punteggi o bilanciamento come effetto collaterale dei VFX.

## Prima di ogni modifica

Verificare branch, working tree, struttura effettiva, build e test. Aggiornare la documentazione insieme al codice.

Architettura verificata: JavaScript ES modules + Vite; gameplay e presentazione di combattimento 2D su Canvas, con componenti Three.js già presenti per alcuni modelli/hangar e renderer ausiliari. Non migrare o riscrivere il motore: rispettare i moduli esistenti e la direzione di gioco 2D.

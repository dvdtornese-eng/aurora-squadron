# Istruzioni per AI — Aurora Squadron

> Dal 22 dicembre 2026 Davide ha scelto Godot 4.8 come motore del gioco 2D. Lo sviluppo continua in `../godot/`.
> Questa cartella resta com'è, come riferimento, finché la versione Godot non è approvata: qui solo correzioni. Il vincolo
> «non migrare motore o renderer» vale per questa versione JavaScript, non per quella nuova.

Prima di intervenire su questa webapp leggere obbligatoriamente:

1. `docs/README.md`
2. `docs/PROJECT-CONTEXT.md`
3. `docs/ART-DIRECTION.md`
4. `docs/COMBAT-VFX-SPEC.md`
5. `docs/TORNIL-AUTH-AND-MENU.md`
6. `docs/IMPLEMENTATION-PLAN.md`
7. `docs/AI-HANDOFF.md`

## Vincoli non negoziabili

- Questa cartella è **Aurora Squadron**, non Aurora Pacifico.
- Mantenere gameplay e presentazione 2D; non migrare motore o renderer.
- Il gioco 3D Aurora Pacific sta in un altro repository (`dvdtornese-eng/aurora-pacific`): qui non c'è.
- Non creare login/password separati: usare l'autenticazione Tornil same-origin.
- Non inventare endpoint di registrazione, login o salvataggio: verificarli nel codice del portale.
- Non cambiare fisica, collisioni, HP, punteggi o bilanciamento come effetto collaterale dei VFX.
- Non dichiarare completato ciò che è solo documentato o prototipato.

## Prima di ogni modifica

Verificare branch, working tree, struttura effettiva, build e test. Procedere per fasi secondo `docs/IMPLEMENTATION-PLAN.md`. Aggiornare la documentazione insieme al codice e riportare esattamente i test eseguiti.

Architettura verificata: JavaScript ES modules + Vite; gameplay e presentazione di combattimento 2D su Canvas, con componenti Three.js già presenti per alcuni modelli/hangar e renderer ausiliari. Non migrare o riscrivere il motore: rispettare i moduli esistenti e la direzione di gioco 2D.

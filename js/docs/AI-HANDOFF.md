# AI Handoff — regole per Claude Code, Codex e agenti successivi

## Prima di lavorare

1. Leggere `docs/README.md`, `PROJECT-CONTEXT.md`, `ART-DIRECTION.md`, `COMBAT-VFX-SPEC.md`, `TORNIL-AUTH-AND-MENU.md` e `IMPLEMENTATION-PLAN.md`.
2. Controllare il branch e lo stato Git; non sovrascrivere modifiche non committate dell'utente.
3. Verificare il codice corrente: la documentazione è una specifica, non prova che le feature siano già implementate.
4. Individuare i comandi build/test correnti nel package.json principale.
5. Non assumere che Aurora Squadron sia Aurora Pacifico.

## Confini

- Modificare solo `app-sorgenti/aurora-squadron/` e le API Tornil strettamente necessarie, dopo averne documentato la necessità.
- Non modificare `app-sorgenti/aurora-squadron/pacifico/`.
- Non applicare le modifiche a tutto il portale.
- Non creare un secondo account system per il gioco.
- Non migrare a Godot, Unity o a un nuovo motore.
- Non introdurre un nuovo renderer 3D né ampliare quello esistente senza necessità documentata e approvazione.
- Il progetto contiene già Three.js in componenti ausiliari (hangar/modelli): non rimuoverlo né descrivere l'intero progetto come Canvas-only.
- Conservare il gameplay 2D e il comportamento attuale salvo richiesta esplicita.

## Architettura corrente

Il gioco è JavaScript ES modules + Vite + Canvas 2D, con loop in `src/main.js`. Moduli importanti: `core.js`, `state.js`, `flow.js`, `overlay.js`, `combat.js`, `director.js`, `draw.js`, `audio.js`. Esiste `render3d.js`: non estenderlo per questa iniziativa e non presumere che tutto il rendering attuale sia già puramente 2D.

Per la sessione Tornil usare `GET /api/sessione.php`; non leggere cookie HttpOnly dal client. Il login è gestito da Tornil (`POST /api/accesso.php` e route ufficiale del portale), non dal gioco. Prima di aggiungere link di registrazione, verificare il flusso account effettivo.

## Metodo di implementazione

- Preferire piccoli moduli coesi e API esplicite.
- Evitare dipendenze circolari tra moduli.
- Non aggiungere framework se vanilla JS basta.
- Usare delta time e clock monotono per timing.
- Evitare allocazioni per frame e filtri costosi ripetuti.
- Preferire sprite sheet, cache, pooling e fallback.
- Non cambiare collisioni, HP, punteggi o RNG per introdurre effetti.
- Considerare accessibilità e prestazioni mobili.
- Aggiornare i documenti quando i nomi dei moduli, gli endpoint o le decisioni cambiano.

## Consegna per ogni fase

Fornire:
- riepilogo dei file modificati;
- motivazione architetturale;
- build e test eseguiti con esito;
- eventuali test manuali non eseguiti;
- screenshot o registrazione prima/dopo quando riguarda UI/VFX;
- problemi residui e passo successivo;
- aggiornamento della checklist in `IMPLEMENTATION-PLAN.md`.

Non dichiarare una funzione completata se esiste soltanto la documentazione o un mockup.

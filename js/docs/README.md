# Aurora Squadron — documentazione tecnica

Questa cartella contiene la fonte di verità per le modifiche a **Aurora Squadron**. Non applicare automaticamente queste specifiche ad Aurora Pacifico, che è un'applicazione distinta.

> Dal 22 dicembre 2026 il gioco vive in questo repository, nella cartella `js/`. Dove questi documenti scrivono
> `app-sorgenti/aurora-squadron/` si intende `js/`; `pacifico/` è il repository `dvdtornese-eng/aurora-pacific`. Il portale
> Tornil (accesso, sessione, classifica) è un altro repository, privato.

## Documenti

- [PROJECT-CONTEXT.md](./PROJECT-CONTEXT.md) — architettura verificata, vincoli e mappa dei moduli.
- [ART-DIRECTION.md](./ART-DIRECTION.md) — direzione visiva 2D e principi di leggibilità.
- [COMBAT-VFX-SPEC.md](./COMBAT-VFX-SPEC.md) — specifica implementativa degli effetti di combattimento.
- [TORNIL-AUTH-AND-MENU.md](./TORNIL-AUTH-AND-MENU.md) — menu, account Tornil e single sign-on.
- [IMPLEMENTATION-PLAN.md](./IMPLEMENTATION-PLAN.md) — fasi, criteri di accettazione e piano di test.
- [AI-HANDOFF.md](./AI-HANDOFF.md) — istruzioni obbligatorie per Claude Code, Codex e agenti successivi.

## Regola di precedenza

Prima di modificare codice, leggere tutti i documenti qui sopra e verificare che l'implementazione reale non sia cambiata rispetto alla fotografia architetturale descritta in PROJECT-CONTEXT.md. In caso di divergenza, aggiornare prima la documentazione con ciò che è stato verificato nel codice.

## Stato

Documentazione iniziale approvata. Non implica che le funzionalità descritte siano già implementate. Le attività vanno segnate come completate solo dopo modifica del codice, build e test.

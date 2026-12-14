# G1 — Decision Log e matrice delle decisioni
## Aurora Squadron 2D

Data: 14 dicembre 2026  
Versione: 1.0  
Stato: baseline progettuale proposta; nessuna implementazione runtime autorizzata da questo documento.

| ID | Decisione | Stato | Conseguenza |
|---|---|---|---|
| D-01 | Aurora Squadron 2D e Aurora Pacifico 3D sono prodotti separati | FISSA | Branch, build e roadmap separati |
| D-02 | Il gioco finale è 2D nativo, senza dipendenza runtime Three.js/WebGL | FISSA | G2 progetta renderer Canvas 2D e pipeline sprite |
| D-03 | Struttura multi-campagna e multi-scenario | FISSA | Pacifico 1942 è una campagna, non l'intero prodotto |
| D-04 | Campagne storiche e Frontier fiction sono pacchetti distinti | PROPOSTA BASELINE | Review G1 conferma/modifica prima della produzione |
| D-05 | Il branch fantasy/sci-fi è riferimento di varietà, non materiale da ripristinare integralmente | FISSA | Nessun cherry-pick massivo |
| D-06 | Simulazione, collisioni, spawn, combattimento, audio e VFX attuali vengono valutati per riuso | FISSA | Nessuna riscrittura indiscriminata |
| D-07 | Training guidato è la prima esperienza, poi campagna | PROPOSTA BASELINE | G5 implementa tutorial e onboarding |
| D-08 | Hangar diventa una sezione autonoma | PROPOSTA BASELINE | G5/G6 progettano navigazione e funzioni |
| D-09 | Campagne da 6–10 missioni come target, boss non obbligatorio in ogni missione | TARGET | Quantità finale per pacchetto |
| D-10 | Cinematic Semi-Realistic 2D, silhouette forti, palette controllate, no pink, no AI-generic | FISSA | Art Bible vincolante |
| D-11 | Controller, touch e tastiera supportati | FISSA | Input abstraction in G5 |
| D-12 | Account Tornil integrato, niente credenziali locali duplicate | FISSA | G8 integra sessione e persistenza |
| D-13 | Punteggi e progressione competitivi verificabili server-side | FISSA | G8/G10 affrontano sicurezza e anti-cheat |
| D-14 | Riduzione flash, shake e particelle; rimappatura e leggibilità | FISSA | G5/G6/G9 |
| D-15 | Build e asset con provenienza/licenza e test riproducibili | FISSA | G3/G9/G10 |
| D-16 | Intro cinematiche brevi/skippabili, gameplay non bloccato | FISSA | G7 |
| D-17 | Niente pay-to-win | FISSA | G8 |

## Questioni da validare prima di G2

1. Lista definitiva delle campagne del primo rilascio e loro ordine.
2. Quota contenuti storici rispetto a Frontier fiction.
3. Roster iniziale per campagna e priorità asset.
4. Numero definitivo missioni, boss e challenge per campagna.
5. Budget memoria e target FPS su desktop/mobile di riferimento.
6. Formato sprite sheet, numero direzioni e frame per animazione.
7. Politica difficoltà, assistenze e leaderboard.

Le decisioni FISSE definiscono vincoli e direzione. Le proposte baseline non sono presentate come scelte già approvate dal proprietario in assenza di conferma esplicita.

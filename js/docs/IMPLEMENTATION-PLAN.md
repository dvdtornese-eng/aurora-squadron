# Piano di implementazione

## Principi

- Prima audit, poi modifiche.
- Lavorare per fasi piccole e reversibili.
- Non cambiare fisica, hitbox, bilanciamento, campagne o logica di progressione come effetto collaterale.
- Dopo ogni fase eseguire build e test.
- Aggiornare questa checklist e i documenti quando una decisione cambia.

## Fase 0 — Audit e baseline

- [ ] Leggere tutti i documenti in `docs/`.
- [x] Mappare codice effettivo, menu, flusso, renderer, VFX esistenti, classifica e API.
- [x] Identificare test automatici e procedure di build.
- [ ] Registrare screenshot/video baseline di menu, gameplay, danni, esplosioni, pausa e game over.
- [ ] Misurare FPS/frame time su desktop e dispositivo mobile di riferimento.
- [ ] Verificare le route Tornil di login/registrazione/ritorno e le API punteggi.

**Gate:** non iniziare refactor finché le dipendenze e le route non sono state confermate.

## Fase 1 — Menu e autenticazione Tornil

- [ ] Progettare gerarchia menu desktop/mobile.
- [ ] Implementare un modulo account/sessione che chiama `/api/sessione.php`.
- [x] Visualizzare stato autenticato/ospite.
- [ ] Collegare il pulsante Accedi al flusso ufficiale Tornil (route da verificare).
- [ ] Aggiungere link registrazione solo se il portale ha un flusso pubblico.
- [ ] Al ritorno dal login, aggiornare sessione senza ricaricamenti incoerenti.
- [ ] Verificare sessione scaduta, offline, logout e account disabilitato.
- [ ] Collegare salvataggio punteggi solo dopo verifica/implementazione server-side.

**Gate:** un utente già loggato su Tornil entra nel gioco senza un secondo login; un utente non loggato viene indirizzato al flusso Tornil; nessuna password di gioco viene creata.

## Fase 2 — Combat VFX foundation

- [ ] Introdurre manager VFX riutilizzabile o estendere quello esistente.
- [ ] Centralizzare shake già presente.
- [ ] Implementare hit flash.
- [ ] Implementare preset esplosione multi-layer.
- [ ] Implementare particelle leggere e pooling.
- [ ] Implementare shockwave 2D.
- [ ] Implementare hitstop controllato.
- [ ] Implementare impatti su acqua/terra/aerei.
- [ ] Implementare detriti e fumo progressivo.

**Gate:** tutti gli effetti si possono attivare in test isolati; nessun cambiamento a hitbox o danno.

## Fase 3 — Integrazione gameplay

- [ ] Colpi mitragliatrice.
- [ ] Distruzione aerei leggeri e pesanti.
- [ ] Bombe.
- [ ] Boss e obiettivi grandi.
- [ ] Navi/convogli/strutture, dove presenti.
- [ ] Danni al giocatore.
- [ ] Sincronizzazione audio.

**Gate:** ogni evento ha il preset corretto, gli effetti non coprono il campo di gioco.

## Fase 4 — Rifinitura menu e presentazione

- [ ] Hangar e selezione pilota.
- [x] Carriera, trofei Tornil e statistiche basate sui record persistenti.
- [ ] Classifiche account.
- [ ] Briefing e risultati.
- [ ] Impostazioni VFX/accessibilità.
- [ ] Transizioni e feedback audio-visivi.

**Gate:** tutte le schermate sono navigabili con mouse, touch e tastiera.

## Fase 5 — Ottimizzazione e regressione

- [ ] Test su schermi e DPR differenti.
- [ ] Test fullscreen.
- [ ] Test su dispositivo mobile reale.
- [ ] Test con molti nemici e molte esplosioni simultanee.
- [ ] Test VFX qualità alta/media/bassa.
- [ ] Test camera shake ridotto/disattivato.
- [ ] Test hitstop sovrapposti, pausa, cambio schermata e perdita focus.
- [x] Build Vite dedicata e build completa Tornil eseguite dal workflow GitHub Actions sul commit 6c848027; rieseguire sul commit finale.
- [ ] Verificare che Aurora Pacifico e altre app non siano modificate.

## Definition of Done

Una fase è completata solo quando:
1. codice e documentazione sono aggiornati;
2. build pertinente passa;
3. test pertinenti passano;
4. nessuna regressione nota è lasciata senza nota;
5. screenshot/video dimostrano il risultato;
6. la checklist è aggiornata.


## Stato branch `docs/aurora-squadron-vfx-sso`

La schermata di selezione degli 11 teatri è stata aggiunta: sblocco basato sul teatro massimo raggiunto nel record server, con etichetta REACHED (non COMPLETED) e blocco dei teatri successivi. La CI è stata estesa per includere il lint PHP dei due endpoint coinvolti. Restano necessari il run CI finale, test visuale reale desktop/mobile, verifica autenticata/ospite e smoke test dopo la pubblicazione.

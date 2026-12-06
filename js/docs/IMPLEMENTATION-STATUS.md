# Stato implementazione — 6 dicembre 2026

## Aggiornamento gameplay visibile — 6 dicembre 2026

Questa tranche interviene direttamente sul combattimento in tempo reale, non soltanto su menu o persistenza:

- **Traccianti nemici:** ogni proiettile ostile mostra una scia direzionale luminosa; i colpi dei boss hanno una tinta distinta.
- **Danni progressivi agli obiettivi:** superata la soglia del 68% di danno compaiono fumo persistente e, sotto il 30% di integrità, fiammate intermittenti. L'effetto segue aerei, elicotteri e unità terrestri che espongono i valori HP.
- **Feedback d'impatto:** i colpi a segno producono scintille, schegge e un anello breve; l'impatto sul giocatore produce un feedback dedicato prima della gestione del danno.
- **Hit-stop:** micro-rallentamento temporaneo (28–85 ms) sui colpi e sulle distruzioni più importanti, senza bloccare il loop audio o gli input del browser.
- **Esplosioni navali:** la distruzione delle imbarcazioni genera spruzzi e onde concentriche azzurre invece di lasciare un cratere sul terreno.
- **Budget prestazionale:** emissioni e particelle sono limitate; si riutilizza il sistema particellare esistente e non viene introdotto un nuovo motore.

I nuovi effetti sono implementati in `src/update.js`, `src/draw.js`, `src/director.js` e `src/combat.js`. Non sono inclusi in questa tranche: danni persistenti tra missioni, modelli di rottura per singoli componenti o splash differenziati per ogni tipo di superficie.

## Modifiche già presenti nel gioco

### Combat VFX
- Aggiornata la funzione `boom()` in `src/director.js`.
- Esplosioni stratificate: nucleo di scintille, flash breve, schegge, fumo e due onde d'urto.
- Budget particellare adattivo in base al numero di particelle già attive e alla qualità grafica.
- Riutilizzati i tipi di particella e il renderer esistenti: nessuna modifica al motore o al formato dello stato.

### Menu, account Tornil e carriera
- Il menu principale espone lo stato dell'account Tornil.
- Lo stato deriva dall'identità già restituita dalla classifica collegata alla sessione del portale.
- Utente autenticato: indicatore di sessione collegata.
- Utente non autenticato: invito a usare accesso/registrazione centrali Tornil tramite /dashboard.
- Non sono stati introdotti account, password o sessioni locali al gioco.
- Nuovo pannello Flight Career nel menu: missioni registrate, record punti, miglior teatro raggiunto, distanza massima, combo e commendations derivate dai record persistenti.
- Le commendations descrivono traguardi di progressione raggiunti (non vittorie di stage): non vengono attribuite medaglie per boss sconfitti se il database non lo certifica.

## Verifiche automatizzate e funzioni
- Aggiunta schermata `THEATER SELECT` con gli 11 teatri, obiettivi e briefing; gli utenti autenticati possono riprendere dal teatro massimo raggiunto nel record Tornil. Gli ospiti possono avviare il primo teatro. I teatri non raggiunti sono disabilitati.
- La selezione avvia il teatro scelto attraverso il flusso `start({stage})` già esistente; non introduce una progressione parallela né dichiara completamenti non certificati.
- La CI `Verifica Control Center` è passata sulla PR #105: installazione dipendenze, lint PHP, build completa del sito e preparazione PhotoCraft Web. Il deploy successivo ha ripetuto build, test MailVault e lint PHP con esito positivo.

## Verifiche successive al rilascio
1. Eseguire il test visivo manuale su desktop e telefono, con qualità alta/media/bassa e scene affollate: la CI non sostituisce questa verifica.
2. Verificare in sessione Tornil autenticata il menu, la carriera, la selezione teatri e la persistenza dei trofei.
3. Rafforzare l'anti-cheat: punteggio, distanza, stage e combo sono ancora dati client-reported.
4. Proseguire con danni ai singoli componenti, hit-stop configurabile, splash per superfici e rifiniture audio/accessibilità.

## Stato del rilascio
- PR #105 integrata in `main` con commit `30f2e42853437815019ea5c1cea00b202ebdd5df`.
- CI PR #105: run 180, esito `success`.
- Pubblicazione Aruba: run 706, esito `success`; upload FTP e smoke test HTTP completati.
- Smoke test: homepage HTTP 200; dashboard e rotta protetta Aurora Squadron HTTP 302 per ospiti, come previsto.
- Il test visivo manuale su desktop e dispositivi reali non è stato eseguito: non va considerato sostituito dalla build o dallo smoke test.

## Perimetro
Questa implementazione riguarda esclusivamente Aurora Squadron principale. Non modificare `pacifico/` o `volo/` senza una richiesta esplicita separata.


### Trofei Tornil collegati ad Aurora Squadron
- Riutilizzato il catalogo centrale `TROFEI` e la tabella persistente `trofei` del portale: nessuna tabella di medaglie separata nel gioco.
- Aggiunti traguardi Aurora: prima sortita registrata, quinto teatro, undicesimo teatro, combo 20 e distanza massima 100 km.
- Le metriche sono lette da `aurora_punteggi` lato server; lo sblocco passa da `controlla_trofei()` e mantiene notifiche e protezione anti-duplicazione del portale.
- Il catalogo centrale controlla prima l'esistenza della tabella Aurora: gli altri traguardi Tornil continuano a funzionare anche per utenti che non hanno mai aperto il gioco.
- `classifica.php` restituisce l'elenco dei trofei personali e lo aggiorna dopo ogni volo registrato; il menu mostra i trofei effettivamente sbloccati, non commendations dedotte solo dal browser.
- Nota di sicurezza: i record sono persistiti e valutati lato server, ma i valori di punteggio/distanza/stage/combo arrivano dal client di gioco e i limiti attuali non costituiscono un sistema anti-cheat. Non presentare questi risultati come prove anti-manomissione.


## Flight Deck redesign — in lavorazione

È stata avviata una revisione strutturale della schermata iniziale: il menu precedente era una lunga colonna di testo e pannelli. La nuova schermata usa il canvas hangar già esistente per mostrare in tempo reale il pilota e il suo aereo 3D anche prima della selezione, introduce gerarchia visiva da centro operativo e organizza le azioni principali (sortie, campagna, hangar), equipaggio, carriera, account Tornil e intelligence. Questa fase interviene sull'esperienza iniziale e sulla navigazione, non soltanto sugli effetti di combattimento. Da verificare con build e prova visiva su viewport desktop e mobile.


## Nuovi piloti e velivoli — Flight Deck

Il roster è stato ampliato da quattro a sei piloti. Aiko Kato / Kitsune e Rafael Costa / Manta sono nuovi personaggi selezionabili con ritratti dedicati, statistiche e modelli 3D procedurali distinti. La build dei modelli viene eseguita nel ciclo di inizializzazione già esistente; non sono stati aggiunti download o dipendenze esterne. Da verificare in prova visiva: proporzioni, leggibilità dei dettagli e resa su dispositivi mobili.

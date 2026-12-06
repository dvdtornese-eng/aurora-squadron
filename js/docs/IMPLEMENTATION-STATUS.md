# Stato implementazione — 6 dicembre 2026

## Aggiornamento gameplay visibile — 6 dicembre 2026

Questa tranche interviene direttamente sul combattimento in tempo reale, non soltanto su menu o persistenza:

- **Traccianti nemici:** ogni proiettile ostile mostra una scia direzionale luminosa; i colpi dei boss hanno una tinta distinta.
- **Danni progressivi agli obiettivi:** superata la soglia del 68% di danno compaiono fumo persistente e, sotto il 30% di integrità, fiammate intermittenti. L'effetto segue aerei, elicotteri e unità terrestri che espongono i valori HP.
- **Feedback d'impatto:** i colpi a segno producono scintille, schegge e un anello breve; l'impatto sul giocatore produce un feedback dedicato prima della gestione del danno.
- **Hit-stop:** micro-rallentamento temporaneo (28–85 ms) sui colpi e sulle distruzioni più importanti, senza bloccare il loop audio o gli input del browser.
- **Esplosioni navali:** la distruzione delle imbarcazioni genera spruzzi e onde concentriche azzurre invece di lasciare un cratere sul terreno.
- **Budget prestazionale:** emissioni e particelle sono limitate; si riutilizza il sistema particellare esistente e non viene introdotto un nuovo motore.

I nuovi effetti sono implementati in `src/update.js`, `src/draw.js`, `src/director.js` e `src/combat.js`. Non sono ancora implementati in questa tranche hit-stop, danni persistenti tra missioni, modelli di rottura per singoli componenti o splash differenziati per ogni tipo di superficie.

## Modifiche già presenti nel branch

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

## Verifiche e funzioni aggiunte nel branch
- Aggiunta schermata `THEATER SELECT` con gli 11 teatri, obiettivi e briefing; gli utenti autenticati possono riprendere dal teatro massimo raggiunto nel record Tornil. Gli ospiti possono avviare il primo teatro. I teatri non raggiunti sono disabilitati.
- La selezione avvia il teatro scelto attraverso il flusso `start({stage})` già esistente; non introduce una progressione parallela né dichiara completamenti non certificati.
- Il workflow GitHub Actions `Verifica Control Center` ha superato una build completa `npm run build` sul commit 6c848027; tale build include il Vite build di Aurora Squadron e anche le altre app previste dal progetto. È stata estesa la CI per eseguire `php -l` anche su `traguardi.php` e `classifica.php`; il nuovo run deve confermare l'ultimo commit.

## Da completare prima del rilascio
1. Attendere esito del nuovo workflow CI sull'ultimo commit (lint PHP aggiuntivo + build completa).
2. Testare il menu con sessione Tornil attiva, sessione assente e link pubblico.
3. Verificare su desktop e telefono la schermata teatri e gli effetti con qualità alta/media/bassa e schermata affollata.
4. Verificare il salvataggio dei record e dei trofei con account di prova; i dati partita sono ancora client-reported e non sono anti-cheat robusto.
5. Confermare la pubblicazione Aruba e lo smoke test specifico della rotta Aurora Squadron (aggiunto a `.github/workflows/pubblica.yml`: la rotta deve reindirizzare gli ospiti al gate Tornil).

## Limiti di questa consegna
Le modifiche sono nel branch `docs/aurora-squadron-vfx-sso` e nella PR #104. La build completa è stata eseguita da GitHub Actions con esito positivo sul commit indicato sopra; il test visuale manuale e la verifica su dispositivi reali restano da fare. Nessuna pubblicazione è avvenuta finché la PR non viene unita a `main`.

## Perimetro
Questa implementazione riguarda esclusivamente Aurora Squadron principale. Non modificare `pacifico/` o `volo/` senza una richiesta esplicita separata.


### Trofei Tornil collegati ad Aurora Squadron
- Riutilizzato il catalogo centrale `TROFEI` e la tabella persistente `trofei` del portale: nessuna tabella di medaglie separata nel gioco.
- Aggiunti traguardi Aurora: prima sortita registrata, quinto teatro, undicesimo teatro, combo 20 e distanza massima 100 km.
- Le metriche sono lette da `aurora_punteggi` lato server; lo sblocco passa da `controlla_trofei()` e mantiene notifiche e protezione anti-duplicazione del portale.
- Il catalogo centrale controlla prima l'esistenza della tabella Aurora: gli altri traguardi Tornil continuano a funzionare anche per utenti che non hanno mai aperto il gioco.
- `classifica.php` restituisce l'elenco dei trofei personali e lo aggiorna dopo ogni volo registrato; il menu mostra i trofei effettivamente sbloccati, non commendations dedotte solo dal browser.
- Nota di sicurezza: i record sono persistiti e valutati lato server, ma i valori di punteggio/distanza/stage/combo arrivano dal client di gioco e i limiti attuali non costituiscono un sistema anti-cheat. Non presentare questi risultati come prove anti-manomissione.

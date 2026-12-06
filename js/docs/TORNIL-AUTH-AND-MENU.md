# Tornil Authentication, SSO e Menu di gioco

## Obiettivo UX

Il menu di Aurora Squadron deve presentare il gioco come una webapp integrata nel portale Tornil. L'utente già autenticato su Tornil deve risultare autenticato anche nel gioco senza digitare nuovamente le credenziali.

**Non creare un account/password separato per Aurora Squadron.** Tornil è la fonte di verità per identità, autenticazione e stato dell'account.

## Integrazione verificata

L'app è pubblicata sotto lo stesso dominio del portale. Sono disponibili:

- `GET /api/sessione.php`: stato sessione, utente e token CSRF.
- `POST /api/accesso.php`: login Tornil con nome utente, password e CSRF.
- Cookie sessione Tornil condiviso sul dominio, HttpOnly e SameSite=Lax; in HTTPS usa il prefisso `__Host-` e Path=/.
- Il gate Tornil protegge il percorso delle app.

Quindi il gioco deve interrogare `/api/sessione.php` con `fetch` same-origin e `credentials: 'same-origin'`. Non leggere né copiare il cookie da JavaScript: è HttpOnly per scelta di sicurezza.

## Comportamento richiesto

### Caso 1 — utente già autenticato su Tornil

1. All'apertura del menu, chiamare `GET /api/sessione.php`.
2. Se `autenticato === true`, mostrare nome utente/profilo sintetico e stato connesso.
3. Non mostrare form di login o registrazione.
4. Collegare punteggi, progressi e classifiche all'identificativo account Tornil, dopo aver verificato le API già esistenti.
5. Prevedere un'azione per tornare alla dashboard Tornil.

### Caso 2 — utente non autenticato

1. Mostrare chiaramente che per salvare progressi e comparire nelle classifiche è necessario accedere.
2. Pulsante principale: **Accedi con Tornil**.
3. Il pulsante deve portare al flusso di accesso ufficiale del portale, con ritorno all'app tramite parametro di ritorno validato.
4. La registrazione deve essere quella del portale Tornil: link **Crea un account Tornil** solo se esiste un flusso pubblico di registrazione abilitato. Se gli account sono creati/invitati dagli amministratori, spiegare questa modalità e non inventare una registrazione autonoma nel gioco.
5. Dopo il login, tornare ad Aurora Squadron e ripetere `GET /api/sessione.php`.
6. Consentire partita ospite solo se coerente con le regole attuali; distinguere chiaramente progressi locali da progressi salvati nell'account.

## Sicurezza e implementazione

- Non duplicare login, password, hash, sessioni o tabella utenti.
- Non memorizzare password in localStorage/sessionStorage.
- Non passare token sessione in URL.
- Non usare iframe per simulare il login.
- Non fidarsi di nome utente o ID forniti dal client per salvare punteggi.
- Le API che salvano punteggi devono ricavare l'utente dalla sessione Tornil lato server.
- Le POST devono verificare CSRF e origine secondo le convenzioni Tornil.
- Usare solo API same-origin; niente provider esterni aggiunti senza decisione esplicita.
- Gestire sessione scaduta, rete non disponibile, account disabilitato e risposta API non valida.
- Aggiornare stato account al ritorno da login/logout e al focus della finestra.
- Non fare polling aggressivo: controllo iniziale e aggiornamenti su eventi di navigazione/focus.

## Menu: struttura proposta

1. Marchio e titolo AURORA SQUADRON.
2. Pannello account: avatar/iniziale, nome Tornil, stato connesso; oppure CTA Accedi con Tornil.
3. Pulsante primario: CONTINUA / NUOVA MISSIONE.
4. Campagna e selezione missione, secondo sistemi già presenti.
5. Hangar / selezione pilota e aereo.
6. Carriera: progressi, medaglie, statistiche.
7. Classifica: personale e globale, se supportate dalle API.
8. Impostazioni: audio, qualità effetti, riduzione camera shake, controlli.
9. Collegamento “Torna a Tornil”.

Il menu deve mantenere la direzione militare/cinematografica del gioco, ma avere gerarchia e navigazione più chiare. Non rimuovere selezione pilota, dossier, test mode o funzioni esistenti senza verifica e approvazione.

## Account, progressi e privacy

Separare:
- preferenze locali non sensibili;
- progressi sincronizzati associati all'account Tornil;
- punteggi validati dal server.

Definire chiaramente cosa succede quando l'utente gioca offline, cambia dispositivo, esce dall'account o viene disattivato. Non sovrascrivere progressi server con dati locali più vecchi senza una regola di merge esplicita.

## Verifiche necessarie prima di implementare

- Individuare la route reale del login Tornil e la modalità di ritorno sicuro.
- Verificare se esiste registrazione pubblica o solo invito/creazione amministrativa.
- Verificare API leaderboard/progressi e schema dati.
- Verificare come il gioco viene aperto tramite dashboard e link pubblici.
- Verificare logout e scadenza sessione.
- Non inventare endpoint mancanti: se servono nuove API, documentarne schema, autorizzazioni, CSRF, validazione e migrazione prima di implementarle.

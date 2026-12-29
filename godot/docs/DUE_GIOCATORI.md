# Secondo giocatore col telefono

Un amico usa il proprio telefono come secondo joystick nella stessa partita.

Le dieci partite fatte apposta per due sono in `DUO.md`.

Nel browser INVITE compare solo dove `incontro.php` risponde; nell'app c'è sempre (vedi «Nell'app»). È una schermata del gioco (`scripts/ui/invite_screen.gd`); il riquadro HTML di `due.js` e il suo
pulsante tondo 2P restano solo per le versioni che non ce l'hanno.

## Come si gioca
1. Chi gioca: **TWO PLAYERS** (o la pausa), **INVITE**, **GET A CODE**: compare un codice di quattro caratteri. Si fa tutto anche col controller.
2. L'amico: apre lo stesso gioco, **TWO PLAYERS**, **INVITE**, **JOIN AS PLAYER 2** e scrive il codice. Il suo schermo è un controller,
   in verticale o in orizzontale: levetta a sinistra, speciale, bomba e missili vicini a destra, in alto uscita, sensibilità e
   pausa. La levetta si vede come una levetta ma vale come il dito di chi gioca: l'aereo fa la stessa strada del pollice
   (1.0× è come toccare il proprio telefono; resta salvata su quel telefono).
3. I due telefoni stanno sulla **stessa Wi-Fi**.

L'amico entra su tornil.it con un accesso suo e deve poter vedere il gioco. Quando il sito avrà
gli account «solo un'app», uno di quelli su Aurora Squadron 2D basta. Dal link pubblico `/p/…` (senza account) si può fare solo
da joystick: TWO PLAYERS, INVITE, JOIN AS PLAYER 2.

## Nell'app (iPhone, iPad, PC)
Due telefoni sulla stessa Wi-Fi, senza passare dal sito.
1. Chi gioca: **TWO PLAYERS**, **INVITE**, **GET A CODE**: compare un QR, con l'indirizzo scritto sotto.
2. L'amico lo inquadra con la fotocamera: il suo browser apre il controller, già collegato. Non gli serve il gioco, né un accesso, né internet.
   Senza una Wi-Fi in comune basta l'hotspot di uno dei due.

- Il gioco apre due porte sul proprio indirizzo di casa (`scripts/native/lan_duo.gd`): dalla prima (8042) dà la pagina del controller, la stessa del
  sito (`data/joy`), sulla seconda (8043) riceve la riga di dito e tasti (WebSocket). Le apre solo GET A CODE, le chiude DISCONNECT.
- **Nessun permesso da chiedere**: per Apple (TN3179) ricevere collegamenti TCP non richiede il permesso per la rete locale, e il browser ne è
  escluso. Vale finché il gioco non cerca nessuno: niente UDP, niente Bonjour, niente collegamenti in partenza.
- Passano solo il dito, i conteggi dei tasti e un battito, in chiaro e dentro la rete di casa. Niente nomi, niente salvato, niente esce. Si entra solo
  con il codice di quattro lettere che sta nell'indirizzo, nuovo a ogni partita in due. Le righe che non hanno la forma giusta si buttano.
- Tornando nell'app le porte si riaprono con lo stesso codice e l'amico rientra da solo. A schermo bloccato no: l'iPhone ferma il gioco.
- Lo schermo dell'amico può spegnersi se non lo tocca per un po': il browser tiene acceso lo schermo solo sulle pagine https.
- Il QR lo disegna `scripts/services/qr_code.gd`, senza librerie.
- Su una rete solo IPv6 il QR porta un indirizzo IPv6 fra parentesi quadre, troppo lungo da scrivere: si vede solo il quadrato (`LanDuo.choose`).
- Prove: `res://tests/prova_rete.gd`; `node tests/web/prova_rete.cjs <copia del progetto>` con un browser vero al posto del secondo telefono.
- Alcune Wi-Fi di alberghi e scuole non lasciano parlare i telefoni fra loro: lì serve l'hotspot. Android: prima di riaprire quella versione va
  aggiunto il permesso `INTERNET` al suo profilo.

## Quanto dura il collegamento
Finché i due ci sono. Se cade (schermo bloccato, cambio di app, pagina ricaricata) si riprende da solo, senza riscrivere il
codice. Il secondo esce quando tocca **LEAVE**: il suo aereo se ne va subito e con lo stesso codice può rientrare. La partita
in due si chiude quando chi ospita sceglie **DISCONNECT** nella schermata dell'invito, o dopo mezz'ora senza nessuno collegato. Intanto i due schermi restano accesi, dove il telefono lo
permette. Mentre il secondo manca il suo aereo esce (nelle partite per due lo guida il computer).

## Com'è fatto
- Niente Bluetooth: Safari su iPhone non ha Web Bluetooth. I telefoni si parlano con WebRTC (canale dati). La riga mandata è `x,y,bombe,missili,speciale,pausa`: totali
  del dito (in larghezze dello schermo) e dei tocchi, così un messaggio perso non perde niente.
- Il punto d'incontro è `platforms/web/incontro.php`, pubblicato accanto al gioco (stanze da 10 minuti fra i dati privati del
  sito): ci passa solo lo scambio iniziale. Dal link pubblico accetta solo chi entra con il codice
  (`offer`, `read`); aprire, chiudere e rispondere restano a chi ha l'accesso. Protocollo: POST
  JSON con intestazione `X-Aurora-Due: 1`; `open` (con `code` per riavere il proprio), `offer`, `answer`, `read`, `close`. Il collegamento si tiene d'occhio con un battito
  (`hb`) al secondo da chi ospita; `bye` dice che uno è uscito.
- Pagine: `platforms/web/due.js` (chi gioca), `data/joy/joy.html` e `joy.js` (l'amico, anche per l'app).
- Nel gioco: `scripts/gameplay/wingman.gd` (regole) e `scripts/services/remote_pad.gd`, che legge `window.auroraDue` (nell'app `scripts/native/lan_duo.gd`). Senza
  nessuno collegato la partita è quella di sempre.
- Il secondo aereo ha tre vite sue (rientra dopo 6 s), spara da solo al 60% della forza. Colpi e speronamenti lo feriscono.
  La sensibilità del suo dito si regola sul suo telefono. Un volo in due non va in classifica.
- Raccoglie monete, bonus, armi e prigionieri. Potenza, bombe, missili, monete e carica speciale sono della squadra; l'arma
  raccolta, la vita e lo scudo vanno a chi li prende. Bombe, missili e speciale lanciati da lui partono dal suo aereo.
- Prova nel browser: `node tests/web/prova_due.cjs <cartella esportata>` (due pagine e un punto d'incontro finto).

## Cosa manca
- Reti diverse o dati del telefono: serve un servizio esterno (STUN, e a volte un server d'appoggio). Non c'è.
- Ancora solo del primo giocatore: bersagli dei nemici, urti e raggi dei boss.
- Il telefono del secondo non mostra quante bombe e missili restano: si leggono sullo schermo di chi gioca.

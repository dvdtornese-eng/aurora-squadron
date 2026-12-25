# Secondo giocatore col telefono

Richiesta di Davide del 23/12/2026: un amico usa il proprio telefono come secondo joystick nella stessa partita.

Le dieci partite fatte apposta per due sono in `DUO.md`.

INVITE compare solo dove `incontro.php` risponde. È una schermata del gioco (`scripts/ui/invite_screen.gd`); il riquadro HTML di `due.js` e il suo
pulsante tondo 2P restano solo per le versioni che non ce l'hanno.

## Come si gioca
1. Chi gioca: **TWO PLAYERS** (o la pausa), **INVITE**, **GET A CODE**: compare un codice di quattro caratteri. Si fa tutto anche col controller.
2. L'amico: apre lo stesso gioco, **TWO PLAYERS**, **INVITE**, **JOIN AS PLAYER 2** e scrive il codice. Il suo schermo è un controller,
   in verticale o in orizzontale: levetta a sinistra, speciale, bomba e missili vicini a destra, in alto uscita, sensibilità e
   pausa. La levetta si vede come una levetta ma vale come il dito di chi gioca: l'aereo fa la stessa strada del pollice
   (1.0× è come toccare il proprio telefono; resta salvata su quel telefono).
3. I due telefoni stanno sulla **stessa Wi-Fi**.

L'amico entra su tornil.it con un accesso suo e deve poter vedere il gioco (Regia → App Manager → Vetrina). Quando il sito avrà
gli account «solo un'app», uno di quelli su Aurora Squadron 2D basta. Dal link pubblico `/p/…` (senza account) si può fare solo
da joystick: TWO PLAYERS, INVITE, JOIN AS PLAYER 2.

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
- Pagine: `platforms/web/due.js` (chi gioca), `joy.html`/`joy.js` (l'amico).
- Nel gioco: `scripts/gameplay/wingman.gd` (regole) e `scripts/services/remote_pad.gd`, che legge `window.auroraDue`. Senza
  nessuno collegato la partita è quella di sempre.
- Il secondo aereo ha tre vite sue (rientra dopo 6 s), spara da solo al 60% della forza. Colpi e speronamenti lo feriscono.
  La sensibilità del suo dito si regola sul suo telefono. Un volo in due non va in classifica.
- Raccoglie monete, bonus, armi e prigionieri. Potenza, bombe, missili, monete e carica speciale sono della squadra; l'arma
  raccolta, la vita e lo scudo vanno a chi li prende. Bombe, missili e speciale lanciati da lui partono dal suo aereo.
- Prova nel browser: `node tests/web/prova_due.cjs <cartella esportata>` (due pagine e un punto d'incontro finto).

## Cosa manca
- Reti diverse o dati del telefono: serve un servizio esterno (STUN, e a volte un server d'appoggio). Non c'è: lo decide Davide.
- Ancora solo del primo giocatore: bersagli dei nemici, urti e raggi dei boss.
- Il telefono del secondo non mostra quante bombe e missili restano: si leggono sullo schermo di chi gioca.

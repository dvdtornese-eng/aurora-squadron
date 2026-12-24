# Secondo giocatore col telefono

Richiesta di Davide del 23/12/2026: un amico usa il proprio telefono come secondo joystick nella stessa partita.

Il pulsante 2P compare solo dove `incontro.php` risponde.

## Come si gioca
1. Chi gioca: menu o pausa, pulsante **2P**, «Invite a second phone»: compare un codice di quattro caratteri.
2. L'amico: apre lo stesso gioco, **2P**, «Use this phone as the joystick», scrive il codice e trascina il pollice.
3. I due telefoni stanno sulla **stessa Wi-Fi**.

L'amico entra su tornil.it con un accesso suo e deve poter vedere il gioco (Regia → App Manager → Vetrina). Quando il sito avrà
gli account «solo un'app», uno di quelli su Aurora Squadron 2D basta. Dal link pubblico `/p/…` (senza account) si può fare solo
da joystick: 2P → «Use this phone as the joystick».

## Com'è fatto
- Niente Bluetooth: Safari su iPhone non ha Web Bluetooth. I telefoni si parlano con WebRTC (canale dati, solo l'ultima posizione).
- Il punto d'incontro è `platforms/web/incontro.php`, pubblicato accanto al gioco (stanze da 10 minuti fra i dati privati del
  sito): ci passa solo lo scambio iniziale. Dal link pubblico accetta solo chi entra con il codice
  (`offer`, `read`); aprire la stanza e rispondere restano a chi ha l'accesso. Protocollo: POST
  JSON con intestazione `X-Aurora-Due: 1`; `open`, `offer`, `answer`, `read`.
- Pagine: `platforms/web/due.js` (chi gioca), `joy.html`/`joy.js` (l'amico).
- Nel gioco: `scripts/gameplay/wingman.gd` (regole) e `scripts/services/remote_pad.gd`, che legge `window.auroraDue`. Senza
  nessuno collegato la partita è quella di sempre.
- Il secondo aereo ha tre vite sue (rientra dopo 6 s), spara da solo al 60% della forza. Colpi e speronamenti lo feriscono.
  La sensibilità delle impostazioni vale anche per la sua levetta. Un volo in due non va in classifica.
- Prova nel browser: `node tests/web/prova_due.cjs <cartella esportata>` (due pagine e un punto d'incontro finto).

## Cosa manca
- Reti diverse o dati del telefono: serve un servizio esterno (STUN, e a volte un server d'appoggio). Non c'è: lo decide Davide.
- Ancora solo del primo giocatore: raccolte e monete, bersagli dei nemici, urti e raggi dei boss. Nessun tasto bomba o missili.

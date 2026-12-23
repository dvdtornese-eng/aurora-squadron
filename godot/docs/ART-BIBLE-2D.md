# Aurora Squadron 2D — guida di stile (Pacifico 1942)

Vale per velivoli, nemici, boss, scenari, effetti e interfaccia. Riprende `ART-DIRECTION.md`
del gioco originale; dove non dice niente, vale quello.
Confrontata con `js/docs/G1-ART-BIBLE.md` (ramo `audit/aurora-squadron-g0`, 14/12/2026). Due scelte diverse: vista dall'alto verticale
invece che leggermente obliqua, perché il gioco ruota nemici e mezzi; boss più grandi di 2–3 volte un nemico, come nel gioco JS.
Gli sprite sono **prerenderizzati** (forme e vernici nostre, cotte in Blender): nel gioco entra solo l'immagine.

**In una riga:** modellini dipinti a mano visti dall'alto in un pomeriggio di sole nel Pacifico. Semirealistico, pulito, leggibile
a colpo d'occhio su un telefono.

## Volume (regola prima di tutte, Davide 23/12/2026)
Niente sprite «di cartone»: ogni cosa in gioco ha il volume degli aerei dei piloti. Regole e prova in `CONTRATTO-ASSET.md`, «Volume».

## Misure e vista
- Campo logico 360 × 640 unità. Sprite ad almeno **4 pixel per unità**, 3 per boss e navi grandi; i nemici piccoli a 5. Il gioco ricava la scala dal manifest.
- Nessuna immagine oltre **4096 pixel** di lato: molti telefoni non la caricano.
- Vista ortografica dall'alto, nord in su. Muso o prua verso −Y a rotazione zero.
- Apertura alare in campo: nemici piccoli 24–32 unità, grandi 40–70, giocatore 43–56 (è il protagonista). Boss 120–250 nel lato lungo.

## Luce
- Un sole solo, in alto a sinistra: verso il sole (x −0,48, y −0,58, z 0,66) in coordinate schermo.
- Luce calda, ombre fredde. Ombre portate in basso a destra, blu scuro `#0b1a2b`, alfa 0,35, bordo sfumato. Più il mezzo è alto, più l'ombra è lontana e piccola.
- Vista «Standard» di Blender, niente AgX o Filmic. Niente contorni neri: il distacco dal fondo viene da ombra, luce sul bordo e colore.
- Gli aerei hanno la mappa delle normali (`normal` nel manifest): esplosioni e lampi (PointLight2D) li illuminano dal lato giusto.

## Colore
| Parte | Colori |
|---|---|
| Alleati | blu marina `#3f5f7a`, verde oliva `#5d6844`, grigio chiaro `#b4b8b4`, metallo `#b9bdbd`; punte d'ala, cofano e fascia di coda nel colore del pilota. Coccarde e simboli con i colori della bandiera di oggi (`PILOTI.md`) |
| Marea Nera (capitolo 1) | antracite `#525c64`, arancio `#e8731c` per bande e stemma, l'onda nera su telo arancio per mezzi e navi |
| Mutanti, macchine, alieni | una luce per famiglia: verde, rossa o arancio, ciano o viola. Tavolozze in `strumenti/bestiario/LEGGIMI.md` |
| Navi | grigio `#5c6468`, ponti in legno `#a08a62`, linoleum `#6b4334`, fascia scura al galleggiamento |
| Insegne | nessuna insegna vera sui nemici; stella bianca su disco blu `#1d3158`, senza tondo rosso, per chi vola con il wildcat |
| Fuoco e colpi | unico accento caldo e saturo della scena; il fondo resta sotto il 45% di saturazione |

Amici e nemici si distinguono in tre modi insieme: insegna, colore della livrea, verso di volo. Mai solo dal colore.

## Dettaglio
- Prima la sagoma, poi 3 o 4 segni forti (insegna, fascia, cofano, tettuccio), poi la grana fine (pannelli, rivetti, graffi, fuliggine).
- I pannelli si vedono ma non comandano: un filo scuro, mai un reticolo.
- Usura credibile: vernice saltata su bordi d'entrata e radici alari, fuliggine dietro scarichi e bocche da fuoco, ruggine e colature sulle navi.
- Stesso nemico, quadri diversi: camion, vagoni e navi minori di tipi diversi (`GroundView.LOOKS`: ogni aspetto vuole il suo `<nome>_dead`). Conta la macchia di colore grande.
- Di notte (luce degli attori sotto 0,9 circa): scarichi accesi sugli aerei, fari sui mezzi, bordo di luna netto in volo e appena accennato a terra e in mare.
- Materiali credibili anche per mutanti e alieni: lamiera, carne, corazza e vetro si riconoscono; niente colori piatti da cartone.

## Movimento
- Virata: 9 pose vere da −40 a +40 gradi, non deformazioni. Il resto del giro (da 60 a 300, ogni 20) sta nel foglio `roll`, per tonneau e avvitamenti.
- Le eliche sono dischi sfocati quasi di taglio, con un riflesso che gira.
- Torrette e cannoni sono pezzi a parte col perno al centro; rinculo di 1–2 unità quando sparano. Ogni nave ha la sua (`turret` nel manifest), grande quanto lo scafo può portarla.
- Le navi hanno baffi di prua a V e schiuma di poppa che si sfilaccia (`ShipWake`, un solo rettangolo con shader). Distrutte, si spezzano in due e
  affondano (`SinkingShip`): 5,6 secondi i boss, 3,4 le altre; restano nafta e rottami.
- I mezzi a terra alzano polvere, lasciano tracce e hanno un'ombra corta; la locomotiva fuma.
- Danni in tre gradi: integro, danneggiato (foglio `damaged` per i mezzi grandi, altrimenti lo shader), in fiamme (fumo e fuoco sui punti `smoke` o `fires`).
- Abbattimento: l'aereo si spezza nei pezzi bruciati di `debris` oppure cade in avvitamento rimpicciolendo; mezzi a terra e navi lasciano il relitto `_dead`.

# Nemici e boss

Richiesta di Davide (22/12/2026): niente aerei giganti fermi in aria, niente nazioni vere, nemici creativi da sala giochi, boss che non siano
solo portaerei. Nomi, parti e quadri di debutto stanno in `scripts/campaign/roster.gd` e in `CAMPAGNA.md`; come si disegnano in
`strumenti/bestiario/LEGGIMI.md`. Qui c'è come vivono in volo.

## Tre regole
1. **Nessuna sagoma ferma.** Ogni nemico si muove con il suo peso: rotori che girano, ali che battono, zampe che seguono la strada fatta,
   inclinazione in virata. La controlla `tests/collaudo/prova_specie.gd` (fermo meno di 0,8 secondi, nessun salto, nessuna virata secca).
2. **Il pericolo si annuncia.** Chi carica si ferma o si illumina prima (`Enemy.charge`); arti e raggi dei boss avvisano per almeno 0,75 secondi,
   con il mirino o la linea sottile. La controlla `tests/collaudo/prova_boss.gd`.
3. **Il peso resta quello della parte.** Un attore nuovo ha la vita e circa i colpi del nemico di cui prende il posto, così il copione e la
   difficoltà tengono. Cambia il modo di volare e di sparare.

## Pezzi che si muovono (`scripts/view/rig.gd`)
Il campo `rig` del manifest elenca i pezzi: immagine, posto, altezza e moto. `Rig` li attacca ad aerei (`AircraftView`), mezzi (`GroundView`) e
boss (`RigBossView`). Una torretta segue la mira, una zampa la strada, una luce la ricarica del colpo. Costano un disegno ciascuno, nessuna
animazione a fogli. Il moto `scorre` fa girare i cingoli: una striscia che si ripete e avanza con la strada fatta. Il serpente ha in più gli anelli che seguono la strada della testa (`BodyChain`, campo `catena`).

## Come si comportano (`scripts/ai/species.gd`)
| Attore | Modo |
|---|---|
| `hornet`, `raptor`, `wasp` | rotta di squadriglia: caccia a elica e bimotore con il pilota in vista, ala volante che scende in picchiata |
| `hornet_mk2`, `raptor_mk2` | gli stessi due aerei senza più nessuno a bordo (quadri 6 e 7): lamiere, cavi, occhio rosso; volano come prima |
| `gunship` | due rotori in fila: si tiene di fronte al giocatore e spara a quattro canne |
| `spore` | rotta di squadriglia, portata dal vento; colpi lenti |
| `stinger` | ronza sul posto col pungiglione puntato, poi si lancia |
| `manta` | plana in una curva larga e accelera passando accanto; non spara |
| `serpent` | nuota, si immerge (lì non si colpisce), riemerge e sputa a ventaglio |
| `crawler` | corre e si ferma, di lato |
| `bloom` | si gonfia e lancia tre semi |
| `maw` | ogni colpo d'ala la tira su e la lascia cadere; tre grumi, ogni tanto un anello |
| `drone` | rotta di squadriglia a scatti e frenate |
| `razor` | taglia il campo a zig zag e spara dove va |
| `gyro`, `gyro_heavy` | si tiene di fronte al giocatore in ritardo, spara dove punta il muso |
| `walker`, `strider` | camminano, con passo loro |
| `pylon` | mira, si illumina, quattro colpi veloci in fila |
| `foundry` | si ferma in alto e sforna droni |
| `skimmer` | hovercraft, si inclina in virata |
| `wisp` | rotta di squadriglia con un giro di vite |
| `saucer` | scatta, si ferma, spara, scatta |
| `orbiter` | larghe ellissi e una girandola di colpi lenti |
| `lance` | prende la mira, la blocca, parte come un dardo |
| `obelisk` | dorme finché non gli si vola vicino |
| `reaver` | scivola di traverso e apre una mezzaluna di colpi con un varco |

Nelle missioni chi fa la parte di `lancer` o `titan` con un carico vola come incursore (`AirAI._raider`): il suo modo torna quando ha finito.

## Boss (`scripts/ai/bosses/`, uno per file)
| Quadro | Tipo | Scontro |
|---|---|---|
| 1 | `zeppelin` | dirigibile corazzato: quattro motori, file di bombe con un varco, la gondola è il punto debole |
| 2 | `land_cruiser` | carro grande come una casa: cingoli che girano, quattro torrette, un colpo di cannone annunciato dalla linea rossa |
| 3 | `flagship` | l'unica portaerei: postazioni che si svegliano una alla volta, caccia dal ponte, la bomba che si scarica in cerchi |
| 4 | `magnatoll` | Magnatoll, la bestia con un atollo sulla schiena: sale dal mare, colpisce con quattro mani palmate, solleva colonne d'acqua; la bocca è il punto debole, la lanterna si spegne |
| 5 | `queen` | vola a otto, chiama le vespe, si raccoglie in alto e si tuffa; senza ali rallenta |
| 6 | `drowned_king` | corazzata e granchio: due chele, due torri, un'onda di colpi con un varco |
| 7 | `hammerhead` | elicottero a due rotori: insegue, si inclina, attraversa il campo con una cortina |
| 8 | `arachne` | ragno meccanico: avanza a passi, si pianta e taglia il campo con un raggio |
| 9 | `overseer` | fabbrica volante: bracci di fuoco che girano, droni, due raggi ai lati quando si infuria |
| 10 | `harvester` | disco: l'iride si apre solo col raggio traente, che trascina verso il centro |
| 11 | `hive_mind` | nave madre: sei nodi tengono chiuso il guscio, poi l'occhio guarda con un raggio |
| 11, dopo | `octopus` | Octopus: polpo in una macchina a otto bracci, quattro si tagliano; la celata lo ripara a metà e si apre quando guarda |

| pirati | `kraken` | il Kraken: emerge con testa, occhi e becco; quattro braccia si tagliano, inchiostro a ventaglio, e intanto braccia sottomarine attorno al giocatore |

Un quadro può avere un secondo boss (`StageData.boss_after`): caduto il primo, suona di nuovo l'allarme (`Sim.next_boss`). Chi cade
contro il secondo riparte da lì.

- `BossBrain` dà gli attrezzi: `ring` e `fan` per i colpi, `glide` per l'inerzia, `reach` per tentacoli e chele (0,8 secondi di carica, il punto
  d'arrivo è bloccato dall'inizio), `next_striker` perché colpiscano uno per volta.
- Il crescendo dei boss sta in quattro numeri in testa al cervello: `health` (vita), `pace` (ritmo degli attacchi), `haste` (velocità dei colpi),
  `crowd` (colpi in più per ventaglio, il triplo nei cerchi). `crowd` pesa più di tutti, `haste` quasi niente. Misure in `ARCHITETTURA.md`.
- `Boss.place` dice dove sta: `AIR` con l'ombra lontana, `SEA` con la scia, `LAND` tra i mezzi. Decide anche come finisce.
- `Boss.add_beam` è un raggio: `warn` secondi di linea sottile, `live` di fuoco, `turn` quanto gira, `pull` se trascina.
- `Boss.guarded` dimezza i colpi sul punto debole finché è chiuso (`open`). Distrutte tutte le parti, è sempre scoperto o la vita è già bassa.
- Le parti nel cervello e i punti `parti` e `nucleo` nel manifest devono coincidere: lo controlla `prova_boss.gd`.

## Braccia a segmenti (`RigBossView`)
Un arto lungo di boss non è più una striscia stirata quando il suo disegno ha nel manifest `anello` (passo in unità): il gioco infila un segmento
pieno ogni `anello` lungo la curva spalla-mano, così piega e si allunga senza aprirsi; `gomito` è il nodo a metà. La mano resta orientata col
braccio (il polso piega poco). Lo usano Magnatoll, il Re Annegato e Octopus; vale anche per un pezzo `frusta` del rig.

## Pirati e Kraken (`scripts/ai/tentacle_ai.gd`, `scripts/view/tentacle_view.gd`)
- **Braccio del Kraken** (`tentacle`): bolle e ombra sott'acqua (1,15 s), il braccio si alza, il cerchio rosso segna dove colpirà (il punto del
  giocatore in quel momento), frusta e resta un attimo, poi torna sotto. Fa male solo fuori dall'acqua; gli si può sparare da quando emerge.
  Disegno e danno usano la stessa spina (`Enemy.spine`), quindi quello che si vede è quello che colpisce. La pelle è una striscia avvolta e
  illuminata come un cilindro (`TentacleSkin`, la usano anche le braccia del boss).
- **Veliero corsaro** (`sloop`) e **galeone** (`galleon`): navi; il galeone spara di fiancata da tutt'e due i lati.
- Nel copione: `tentacles` (`tentacles:pair` a due per volta), `corsairs`, `debut:` e `foe:` con `sloop`, `galleon`, `tentacle`.
  Disegni: `strumenti/bestiario/pirati.py`.

## Aggiungerne uno
Disegno e manifest (bestiario), voce in `Roster.INFO`, misura in `Species.RADIUS`, modo in `Species.fly` o `shoot`; per un boss il cervello, la
riga in `BossBrain.for_type` e `boss_type` nella scheda del quadro (la musica e il verso li dà il capitolo). Le immagini vanno nella cartella del
capitolo: il pacco web (`platforms/web/pacchi.json`) le prende da lì. Poi le due prove qui sopra e `prova_difficolta.gd`.

## Colpi e raggi (`scripts/combat/foe_fire.gd`)
- Dodici forme 3D in un foglio solo, `assets/effects/foe_shots.webp` (si rifà con `strumenti/arte/colpi.py`, `--solo orb` per una riga),
  disegnate in una chiamata da `scripts/view/foe_view.gd` e `shaders/view/foe_shot.gdshader`. Contorno scuro e alone; niente giallo né oro.
- **Tutti sparano puntini rossi** (`Look.ORB`). Ogni nemico ha in più una forma sua, una sola (`GUNS`, `BOSS_GUNS` per i boss): la usa ogni tanto, e solo
  da quando la campagna l'ha insegnata. Quando, quanto spesso e quante insieme lo dice `Ladder` (`SORTITE.md`, «La scala»).
- **Ogni forma fa sempre la stessa cosa** (`WAYS`): il cristallo si spacca, il vuoto svanisce, la sega curva. Un nemico nuovo prende una forma che c'è già,
  o ne porta una nuova con il suo gradino nella scala.
- Modi: colpi che svaniscono (trasparenti non feriscono, lampeggiano prima di tornare), che accelerano, che piegano, che serpeggiano,
  mine che lampeggiano e si spaccano in tre (mai addosso al giocatore). Gli zombie hanno la loro tabella (`UNDEAD`).
- Raggi dei nemici comuni (`RAY_OWNERS`, dal quadro 13; girano dal 34): avviso di 1,25 s con la linea dove bruceranno, mira fissata all'inizio, al massimo
  due insieme, si spengono abbattendo chi li carica. Il giocatore simulato li schiva (`tests/collaudo/pilota_umano.gd`).

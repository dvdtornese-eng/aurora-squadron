# Rotten Skies, la modalità a ondate

Richiesta di Davide del 22/12/2026: una modalità zombie, «cioè un quadro in cui si va a ondate e ondate di aerei zombi». Sta nel menu
principale, a parte dalla campagna. Nomi, regole e grafica sono nostri. Dopo il lampo i relitti del Pacifico risalgono dal mare e volano ancora.

## Come si gioca
- **Tornano sempre.** Uno zombie che esce in basso rientra dall'alto più veloce: un'ondata finisce solo quando sono caduti tutti. Gli ultimi
  tre corrono, così la fine non si trascina.
- **Emergono dall'acqua.** Quasi tutti risalgono dal mare infestato, con un ribollio verde che li annuncia; un gruppo ogni quattro scende dal cielo.
- **Una novità per ondata.** 1 husk, 3 shrieker (urla e si butta), 4 bloater (scoppia e trascina i vicini), 6 spitter (sputa e tiene le distanze),
  7 wraith (il fantasma di un husk abbattuto), 8 prima ondata di soli shrieker, poi ogni cinque.
- **La marea** ogni cinque ondate: più zombie, tutti dall'acqua; passata la marea arrivano una vita e una bomba. **Niente boss** (richiesta di
  Davide, 22/12/2026).
- **Pausa di 7,6 secondi.** Scendono tre casse in tre corsie: se ne prende una e vale per tutta la partita (sette premi, ognuno con un massimo).
  La calamita non le attira.
- **Aiuti speciali** ogni 16-26 abbattimenti, a turno: OVERKILL (un colpo basta), PAYDAY (punti doppi), PURGE (cadono tutti), FULL RACKS.
- **Niente ripresa.** Si ricomincia dalla prima ondata. Le monete raccolte valgono come nella campagna, i potenziamenti dell'hangar anche.
- **Primato a parte** (`Profile.survival`: ondata, punti, zombie abbattuti, partite). Non tocca primati, registro e «Continue» della campagna, e alla
  classifica del sito non si manda niente: è una scelta di Davide se e come farlo.

## Dove sta
| Cosa | Dove |
|---|---|
| Regole: ondate, premi, aiuti, bonus | `scripts/survival/survival.gd` (`sim.survival`, nullo nella campagna) |
| Volo degli zombie | `zombie_ai.gd` nella stessa cartella |
| Bende, corde e acqua che ribolle | `scripts/view/rags_layer.gd` |
| Scheda del quadro | `data/stages/stage_20.tres`. Il 20 non è in `Campaign.ORDER` |
| Scenario | tema `rotten_skies` in `tools/environments/themes.py`; la mappa è quella di `coral_sea` (`SceneryMap.SAME_MAP`), già nel pacco del volo |
| Immagini | `assets/zombies/`, cotte da `strumenti/sprite/produci.py zombie` (forme in `mezzi/zombie.py`); locandina da `locandina_zombie.py` |
| Effetti | `burst_zombie`, `burst_toxic`, traccianti `toxic` in `resources/vfx/` |
| Casse e aiuti in volo | `scripts/view/items_layer.gd` |
| Pagina del menu, HUD | `scripts/ui/survival_screen.gd`; `_draw_wave` e `_draw_powers` in `hud_gauges.gd` |

## Peso
Sul web è un pacco a sé (`zombies`), l'ultimo a scaricarsi: chi entra nella pagina lo fa passare davanti. Il primo pacco non cresce;
quello del volo prende tuono e fuoco (0,14 MB), che prima arrivavano con il capitolo 1.
Mai più di 26 zombie in volo (`CROWD`), e i loro colpi restano pochi. Calcolo per fotogramma all'ondata 17: 1,2 ms in media, contro 2,2 del quadro 11
(stesso computer, senza disegno). Fluidità su un telefono vero [DA VERIFICARE].

## Difficoltà misurata
Giocatore simulato, difficoltà normale, senza potenziamenti, 22/12/2026 (sei partite ciascuno, senza boss): principiante ondata 13-18
(una partita finita all'8), medio 17-20, esperto 15-18; da 6 a 9 minuti nella maggior parte dei casi. Vita degli zombie ×1,27 a ondata.
Il simulato «esperto» non va oltre il «medio»: numeri da confrontare tra loro, non con persone vere.

## Prove
- `res://tests/collaudo/prova_ondate.gd`: tutte le regole qui sopra. Con `-- misura=6` gioca partite intere e dice a che ondata si arriva.
- `res://tests/collaudo/partita_fotografata.gd -- quadro=20 ondata=10`: foto nella scena vera, dall'ondata voluta.
- `res://tests/prova_prestazioni.gd -- quadro=20 ondata=17`: tempo di calcolo.

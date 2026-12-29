# Piloti e aerei

Aerei di ogni nazionalità, compresi un mezzo umano e un alieno, scelti come i personaggi di un picchiaduro.
Il gioco non è contro nessun popolo: il nemico della campagna non ha bandiera (`CAMPAGNA.md`). I personaggi sono tutti inventati da noi.

## Regole
- **Si aprono volando** (`OFFICINA.md`): chi comincia ne ha tre, chi aveva già un salvataggio li tiene tutti; Sora, Marsh e Ooma hanno gli aerei speciali, che
  si comprano con le monete. Salvataggi e monete sono in comune, i potenziamenti no: ogni aereo ha i suoi. Il primo di `Campaign.PILOT_IDS` è quello di partenza.
- Ogni pilota si riconosce da cinque cose: volto, bandiera, sagoma dell'aereo, colore (accento e traccianti) e un modo di sparare o un'abilità sua.
- Nessuno è il migliore. Chi guadagna in una cosa paga in un'altra, e la misura è sotto. Le tacche (`stats`) seguono i valori di gioco.
- Niente persone vere, simboli di regimi o insegne storiche dell'Asse: si usano le bandiere di oggi e coccarde con i loro colori.

| Pilota | Paese | Aereo | Arma (`gun`) | Abilità |
|---|---|---|---|---|
| Vega | Stati Uniti | F4F Wildcat | `standard` | attira i bonus da lontano |
| Marco | Italia | C.202 Folgore | `standard` | una bomba in più; i cannoni più rapidi |
| Kofi | Ghana | SBD Dauntless | `standard` | scudi del 50% più lunghi; colpi lenti e pesanti |
| Zyx | Stati Uniti | P-38 Lightning | `standard` | i potenziamenti durano il 40% in più |
| Aiko | Australia | P-39 Airacobra | `standard` | il bersaglio più piccolo |
| Rafael | Brasile | TBD Devastator | `standard` | cinque missili al decollo, fino a otto |
| Archie | Regno Unito | Spitfire Mk V | `wings` | le serie durano il 50% in più |
| Sora | Giappone | J7W Shinden | `cannon` | ogni colpo attraversa due bersagli |
| Mei | Cina | P-40 Warhawk | `fangs` | da vicino fa più male |
| Marsh | mezzo umano e mezzo creatura marina | EXO-1 Flying Fish (inventato) | `waves` | un punto di corazza ricresce dopo 20 secondi senza colpi |
| Ooma | aliena che ha disertato | The Crescent (inventato) | `seekers` | ogni 25 secondi un colpo le passa attraverso |
| Greta | Germania | Do 335 Pfeil | `rail` | quattordici razzi per lancio, un lancio in più ogni 40 secondi |
| Misha | Russia | Il-2 Sturmovik | `standard` | corazza da cinque, danno doppio a carri, cannoni e barche |
| Arjan | India | Hurricane Mk II | `fan` | ogni bomba colpisce due volte |
| Colette | Francia | Dewoitine D.520 | `standard` | sfiorare i colpi fa sparare più in fretta, fino al 60% |

## Le armi
`Gun` (`scripts/combat/gun.gd`) dice da dove escono i colpi a ogni livello, quanto corrono, quanti bersagli attraversano e come cambia il danno
con la distanza. Una raffica porta sempre lo stesso danno, livello × potenza del pilota: l'arma cambia il modo di volare, non quanto si è forti.
Per un'arma nuova: un nome in `Gun.IDS`, il suo caso in `Gun.of` e una prova in `tests/prova_piloti.gd`.

## Le abilità
Quelle che cambiano solo un numero (bombe, scudi, calamita, serie) sono campi di `PilotData` letti dove servono. Quelle che agiscono da sole in
volo stanno in `Perks` (`scripts/combat/perks.gd`): la carica è `Sim.perk_t`, la linea sotto l'aereo la mostra (`BarsLayer`), `Sim.perk_used`
fa partire effetto e suono. Un pilota ne ha al massimo una che si ricarica.

## Aggiungere un pilota
1. **Scheda** `data/pilots/<id>.tres` (campi in `scripts/campaign/pilot_data.gd`) e il nome in `Campaign.PILOT_IDS`. `weapon` e `perk` si leggono
   nell'hangar: «NOME — che cosa fa», al massimo una sessantina di lettere.
2. **Aereo**: un modello in `strumenti/sprite/mezzi/` (guida in `strumenti/sprite/LEGGIMI.md`), poi `produci.py`, `giostra.py` e `volo.py`.
   Circa dieci minuti di calcolo l'uno.
3. **Ritratto**: descrizione in `strumenti/arte/ui_illustrazioni.py`, stessa pittura degli altri, volto al centro in alto.
4. **Mappe di vernice**: `strumenti/sprite/mappe.py <modulo>` (`OFFICINA.md`).
4b. **Immagini piccole**: `python3 strumenti/arte/ui_piloti.py` rifà volti, bandiere e aerei fermi dell'hangar. Un paese nuovo vuole la sua bandiera lì dentro.
5. **Pacco web**: vedi sotto.
6. `tests/prova_piloti.gd`, `tests/ui/prova_interfaccia.gd`, `tests/platforms/prova_pacchi.sh` e la misura dell'equilibrio.

## Peso sul web
I primi sei aerei arrivano da soli, dopo il menu. Dal settimo in poi ognuno ha un pacco suo (circa 0,6 MB) che si scarica **solo se il giocatore lo
guarda o lo sceglie** (`ExtraPack.ON_DEMAND`): si possono aggiungere piloti senza allungare l'avvio. Intanto l'hangar mostra le immagini piccole.
Un aereo nuovo va scritto in quattro posti: `ExtraPack.ON_DEMAND`, un gruppo in `platforms/web/pacchi.json`, `ASKED` in `tools/esporta_web.sh` e, se
`exclude_filter` del profilo «Web» non lo copre già, `export_presets.cfg`.

## Equilibrio
Misura del 22/12/2026, con i nemici e i boss nuovi di tutti i capitoli: giocatore simulato medio, primo tentativo, difficoltà normale, nessun potenziamento.

| Pilota | Partite | Quadro 7 | Quadro 11 | Colpi presi | Corazza | Durata del boss |
|---|---|---|---|---|---|---|
| Vega | 20 | 100% | 30% | 2.2 | 3 | 61 s |
| Marco | 20 | 80% | 10% | 2.1 | 2 | 53 s |
| Kofi | 20 | 90% | 60% | 2.2 | 4 | 49 s |
| Jack (`zyx`) | 20 | 70% | 10% | 2.2 | 2 | 42 s |
| Aiko | 32 | 44% | 19% | 2.3 | 2 | 46 s |
| Rafael | 20 | 100% | 40% | 2.4 | 4 | 43 s |
| Archie | 20 | 80% | 40% | 2.4 | 3 | 49 s |
| Sora | 32 | 50% | 6% | 2.7 | 2 | 51 s |
| Mei | 20 | 70% | 30% | 2.4 | 3 | 50 s |
| Marsh | 20 | 100% | 20% | 2.4 | 3 | 54 s |
| Ooma | 32 | 94% | 44% | 1.0 | 2 | 55 s |
| Greta | 20 | 90% | 10% | 2.8 | 3 | 47 s |
| Misha | 20 | 90% | 60% | 3.0 | 5 | 58 s |
| Arjan | 20 | 90% | 20% | 2.7 | 3 | 52 s |
| Colette | 20 | 90% | 40% | 2.0 | 3 | 59 s |

Con dieci partite per quadro l'incertezza è di circa 10 punti sulla media dei due: serve a scoprire chi è fuori scala, non a fare una classifica.
Chi ha più corazza (Kofi, Rafael, Misha) perdona di più: sono gli aerei per cominciare. Chi ne ha due (Marco, Jack, Aiko, Sora) chiede mano ferma.
Il giocatore simulato non sfrutta apposta velocità e abilità, quindi chi vive di quelle in mano a una persona rende probabilmente di più (non misurato).
Chi si allontana di oltre 30 punti dalla media di tutti si ritocca: prima cadenza e danno, poi il raggio del bersaglio, per ultima la corazza, che pesa
più di tutto.

    godot --headless --path . --script res://tests/collaudo/prova_difficolta.gd -- pilota=mei quadro=7 livello=medio partite=10 immortale=1

`immortale=1` fa finire ogni partita: il quadro è passato se i colpi presi sono meno della corazza.

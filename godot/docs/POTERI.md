# Poteri della stella

Chi lavora su questa parte parte da qui.

## 1. Obiettivo
Un libro degli incantesimi vestito da aviazione: quindici aerei,
quindici poteri diversi sul bottone a stella, ognuno con sette gradi che si comprano con l'esperienza fatta volando proprio con quell'aereo.

## 2. Che cosa c'era e che cosa resta
| C'era | Resta |
|---|---|
| bottone a stella, carica che sale abbattendo, comandi (C, V, triangolo, R1) | uguale |
| sei mosse per quindici piloti: nove piloti ne avevano una doppia | le sei mosse restano a chi le rappresenta meglio; gli altri nove ne hanno una nuova. Il nome della mossa non cambia |
| monete → UPGRADES (cannoni, missili, bombe, scudo) | uguali prezzi ed effetti; dal secondo livello serve anche il grado della stella |
| punti di carriera → gradi dell'officina | uguale: i poteri non li toccano |

## 3. Regole di gioco
1. **Il primo grado del primo aereo (Vega) è compreso.** Finché il gioco è tutto aperto (`game/everything_open`) lo è anche quello degli altri.
   Nella versione dei negozi gli altri quattordici partono da zero: la stella non si carica, il suo pulsante non compare e il negozio dice quanto manca.
2. **Gli altri gradi si comprano con l'esperienza dell'aereo** (`Profile.xp`, prezzi in `Powers.PRICES`, vedi «I prezzi»).
3. L'esperienza di un aereo si spende solo per quell'aereo. Quella spendibile è `Profile.xp_free`: tutta quella fatta meno il prezzo dei gradi che si hanno.
4. **Un grado aggiunge qualcosa che si vede**, non una percentuale. I gradi 1, 2 e 3 fanno quello che
   facevano quando i gradi erano tre; dal quarto al settimo la mossa cresce ancora (`Powers.STEPS`).
5. A parità di grado nessun potere è il migliore: al primo grado i nove nuovi stanno nella forbice di danno delle sei mosse di prima
   (`tests/prova_poteri.gd`), così la difficoltà della campagna non si sposta.
6. Vale anche per il secondo giocatore e per gli zombie: è la stessa stella.

### I prezzi
| Volo | vinto | ogni stella | perso | ondata di zombie | quadro del volo lungo |
|---|---|---|---|---|---|
| Esperienza | 60 | 20 | fino a 40, secondo la strada fatta | 15 | 60 |

Un quadro già vinto rende di meno (`Powers.earned`), Easy vale 0,75 e Ace 1,25. Un aereo che ha meno della metà dell'esperienza del migliore ne
prende una volta e mezza, così provarne un altro non costa una campagna.

| Grado | 1 | 2 | 3 | 4 | 5 | 6 | 7 | tutti |
|---|---|---|---|---|---|---|---|---|
| Prezzo | 100 | 300 | 500 | 800 | 1.000 | 1.200 | 1.400 | 5.300 |

Misurato con `tools/tara_voli.py <copia> campagna`: una campagna intera con lo stesso aereo rende fra 5.400 e 5.700 punti d'esperienza. I gradi dal
secondo al settimo arrivano all'incirca dopo i quadri 3, 8, 15, 25, 36 e 49 (`Pacer.RANK_AFTER`): il potere pieno è lungo quanto la campagna.

**I livelli dei potenziamenti seguono la stella** (`Profile.rank_for`): il primo livello è libero, il livello N, dal secondo in poi, vuole il grado N
della stella dello stesso aereo. Le monete da sole non bastano a completare un aereo nei primi quadri.

**Salvataggi prima della versione 6**: i gradi già comprati restano, e il loro prezzo arriva come `Profile.xp_gifts`. I punti di carriera non comprano più
poteri; il grado dell'officina non cambia. **Prima della versione 4**: il primo grado di ogni aereo è in regalo (`Profile.power_gifts`).

## 4. I quindici poteri
Le colonne dicono i primi tre gradi, che cambiano il carattere della mossa. Gli altri quattro, con le misure, sono in `Powers.STEPS` e `Powers.CARDS`.

| Aereo | Potere | `special` | Primo grado | Secondo | Terzo |
|---|---|---|---|---|---|
| Vega | SKY SQUADRON | `strike` | la squadriglia risale lo schermo bombardando | passa due volte | lascia un aiuto |
| Marco | FOLGORE | `storm` | fulmini sui nemici | dura di più | ogni fulmine salta su altri due |
| Kofi | IRON SHIELD | `nova` | onda d'urto, poi scudo | scudo lungo il doppio | una seconda onda |
| Jack (`zyx`) | TWIN LANCE | `lance` | colonna di luce che segue l'aereo | dura di più | molto più larga |
| Aiko | DEAD CALM | `chrono` | nemici e colpi al rallentatore | dura di più | alla fine i colpi fermi diventano monete |
| Rafael | CARNIVAL | `swarm` | trentasei razzi a ricerca | sessanta | ogni razzo scoppia in largo |
| Archie | SCRAMBLE | `guard` | tre Spitfire girano attorno, sparano e fermano i colpi | cinque | alla fine partono sei razzi l'uno |
| Sora | SKY PIERCER | `slash` | cinque tagli di luce attraversano il cielo | otto | ogni taglio è una croce |
| Mei | DRAGON WING | `dragon` | un drago di fuoco risale il campo serpeggiando | torna indietro | sono due |
| Marsh | TIDAL WAVE | `tide` | due onde spazzano lo schermo | tre | la prima ripara la corazza |
| Ooma | TIME RIFT | `rift` | un buco nero ingoia colpi e nemici, poi scoppia | più grande e più lungo | rimanda indietro i colpi ingoiati |
| Greta | ROCKET RAIN | `rain` | razzi dal cielo sui bersagli segnati | molti di più | scoppi larghi il doppio |
| Misha | IRON HAIL | `ice` | tutto gela, e gelato si rompe più in fretta | dura di più | chi si rompe ferisce i vicini |
| Arjan | MONSOON | `cyclone` | una tromba d'aria va a caccia | due | tre, e chi cade lascia monete |
| Colette | BALLET | `bloom` | i colpi nemici diventano petali che tornano a chi li ha sparati | dura di più | i petali attraversano |

## 5. Architettura
- `scripts/campaign/powers.gd` (`Powers`): prezzi, misure di ogni grado (`STEPS`), testi del negozio con le misure fra graffe (`CARDS`). Solo regole, niente stato.
- `scripts/combat/specials.gd`: carica, durata, le sei mosse di prima e lo smistamento. `scripts/combat/wonders.gd`: le nove nuove.
- `PilotData.special_rank` (0–7) si scrive sulla copia della scheda prima del decollo, come `Upgrades.fitted`: la simulazione non sa del negozio.
- `Profile.powers` = { pilota: grado comprato }. Unione fra dispositivi: vale il più alto. L'esperienza spesa si ricava dai gradi, non si salva.
- `scripts/view/specials_view.gd` e `wonders_view.gd` disegnano leggendo la simulazione, senza toccarla. Shader nuovi anche in `ShaderWarmup`.
- `scripts/ui/hangar/power_panel.gd`: il negozio, nella scheda STAR POWER dell'hangar. La stella su un pulsante vuol dire «c'è un grado che ti puoi
  permettere», come la moneta per i potenziamenti.

## 6. Vincoli
- Niente di piatto: volumi, luce, profondità. Niente immagini o suoni di altri.
- Entro 240 disegni a fotogramma (Safari), nessuno shader compilato a volo iniziato, il primo pacco web non cresce.
- Con «meno lampi» e «meno movimento» accesi il potere resta leggibile senza lampeggiare.
- Il caso usa `Sim.arsenal_rng`: le mosse non spostano nemici e bonus della partita.
- Computer e iPhone uguali.

## 7. Fatto quando
1. Quindici piloti, quindici `special` diversi, e ognuna ferisce, protegge o ferma come dice la tabella.
2. Ogni grado cambia qualcosa di misurabile rispetto a quello prima.
3. Si compra con tastiera, dito e controller; senza esperienza il prezzo è spento; il grado dell'officina non scende.
4. Un salvataggio di prima si apre senza perdere i gradi comprati; due dispositivi non pagano due volte.
5. Ogni potere è stato guardato in volo, su schermo alto e largo.

## 8. Come si aggiunge un potere
Una voce in `Specials.KINDS`, le misure in `Powers.STEPS` (mai una che cala, almeno una che cresce), sette testi in `Powers.CARDS`, la regola in `Wonders`, il disegno in `WondersView`, il suono
`arma_mossa_<nome>` (`tools/audio/effetti/gen_poteri.py`, `catalogo.gd`, `Audio.SOTTO`), la figura del negozio (`tests/foto_poteri.gd`).

## Prove
`res://tests/prova_poteri.gd` (regole, gradi, negozio, salvataggi), `res://tests/prova_negozi.gd` (versione chiusa), `res://tests/prova_arsenale.gd`, `res://tests/ui/prova_interfaccia.gd`.

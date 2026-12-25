# Poteri della stella

Richiesta di Davide del 25/12/2026, tradotta in istruzioni per chi progetta e per chi scrive il codice. Chi lavora su questa parte parte da qui.

> «Nel gioco manca la possibilità di fare potenziamenti. Vorrei un sistema tipo i giochi di magia, ma agganciato al tema del gioco: con il
> punteggio puoi comprarti poteri strani (ogni aereo ha un suo potere diverso, quindi il bottone a stella deve fare una mossa diversa per ogni
> aereo). Non cambiare nulla di quello che già c'è e va bene.»

## 1. Ruolo e obiettivo
Sei l'architetto di uno sparatutto verticale già finito e online. **Aggiungi** un libro degli incantesimi vestito da aviazione: quindici aerei,
quindici poteri diversi sul bottone a stella, ognuno con tre gradi che si comprano con i punti fatti volando.

## 2. Che cosa c'era e che cosa resta
| C'era | Resta |
|---|---|
| bottone a stella, carica che sale abbattendo, comandi (C, V, triangolo, R1) | uguale |
| sei mosse per quindici piloti: nove piloti ne avevano una doppia | le sei mosse restano a chi le rappresenta meglio; gli altri nove ne hanno una nuova. Il nome della mossa non cambia |
| monete → UPGRADES (cannoni, missili, bombe, scudo) | uguale: prezzi, effetti e schermata |
| punti di carriera → gradi dell'officina | uguale: spendere punti **non** abbassa il grado, i primati o le stelle |

## 3. Regole di gioco
1. **Il primo grado è di tutti, subito**: finché il gioco è in prova è tutto aperto, quindi la stella funziona su ogni aereo senza comprare niente.
2. **Il secondo e il terzo si comprano con i punti** (`Powers.PRICES`: 60.000 e 240.000). Un quadro ne dà fra 45.000 e 600.000: il primo acquisto
   arriva dopo il primo quadro, un potere completo dopo quattro o cinque. Tutti e quindici costano 4,5 milioni, metà di una campagna.
3. I punti spendibili sono quelli di carriera meno il prezzo dei poteri che si hanno. Valgono anche quelli fatti prima che il negozio esistesse.
4. **Un grado aggiunge qualcosa che si vede**, non una percentuale. Il secondo allunga o moltiplica, il terzo dà un effetto nuovo.
5. A parità di grado nessun potere è il migliore: al primo grado i nove nuovi stanno nella forbice di danno delle sei mosse di prima
   (`tests/prova_poteri.gd`), così la difficoltà della campagna non si sposta.
6. Vale anche per il secondo giocatore e per gli zombie: è la stessa stella.

## 4. I quindici poteri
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
- `scripts/campaign/powers.gd` (`Powers`): prezzi, gradi, testi del negozio. Solo regole, niente stato.
- `scripts/combat/specials.gd`: carica, durata, le sei mosse di prima e lo smistamento. `scripts/combat/wonders.gd`: le nove nuove.
- `PilotData.special_rank` (1–3) si scrive sulla copia della scheda prima del decollo, come `Upgrades.fitted`: la simulazione non sa del negozio.
- `Profile.powers` = { pilota: grado comprato }. Unione fra dispositivi: vale il più alto. I punti spesi si ricavano dai gradi, non si salvano.
- `scripts/view/specials_view.gd` e `wonders_view.gd` disegnano leggendo la simulazione, senza toccarla. Shader nuovi anche in `ShaderWarmup`.
- `scripts/ui/powers_screen.gd`: il negozio. Ci si arriva da POWERS nel menu principale e dalla stella nell'hangar. La stella su un pulsante vuol
  dire «c'è un potere che ti puoi permettere», come la moneta per i potenziamenti.

## 6. Vincoli
- Niente di piatto: volumi, luce, profondità. Niente immagini o suoni di altri, niente servizi a pagamento.
- Entro 240 disegni a fotogramma (Safari), nessuno shader compilato a volo iniziato, il primo pacco web non cresce.
- Con «meno lampi» e «meno movimento» accesi il potere resta leggibile senza lampeggiare.
- Il caso usa `Sim.arsenal_rng`: le mosse non spostano nemici e bonus della partita.
- Computer e iPhone uguali.

## 7. Fatto quando
1. Quindici piloti, quindici `special` diversi, e ognuna ferisce, protegge o ferma come dice la tabella.
2. Ogni grado cambia qualcosa di misurabile rispetto a quello prima.
3. Si compra con tastiera, dito e controller; senza punti il prezzo è spento; il grado dell'officina non scende.
4. Un salvataggio di prima si apre senza perdere niente e con i suoi punti da spendere; due dispositivi non pagano due volte.
5. Ogni potere è stato guardato in volo, su schermo alto e largo.

## 8. Come si aggiunge un potere
Una voce in `Specials.KINDS` e `SECONDS`, i testi in `Powers.CARDS`, la regola in `Wonders`, il disegno in `WondersView`, il suono
`arma_mossa_<nome>` (`tools/audio/effetti/gen_poteri.py`, `catalogo.gd`, `Audio.SOTTO`), la figura del negozio (`tests/foto_poteri.gd`).

## Prove
`res://tests/prova_poteri.gd` (regole, gradi, negozio, salvataggi), `res://tests/prova_arsenale.gd`, `res://tests/ui/prova_interfaccia.gd`.

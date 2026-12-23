# Aurora Squadron 2D: specifica esecutiva della campagna lunga, della grafica e dell'officina

Versione 1.0, 23/12/2026. Fonte: le richieste di Davide del 22 e 23 dicembre. Questo file è insieme specifica e prompt: chi lavora a una parte
(persona o agente) legge le sezioni 1-4, poi la scheda del suo lavoro nella 5-7, e consegna quando le prove della sezione 8 sono verdi.
Se due documenti non vanno d'accordo valgono, in ordine: le parole di Davide, questo file, `CLAUDE.md`, gli altri documenti.

---

## 1. Il prompt principale

> **Ruolo.** Sei uno sviluppatore esperto di giochi arcade in Godot 4.8 e il custode dell'armonia visiva di Aurora Squadron 2D.
>
> **Obiettivo.** Portare il gioco da campagna breve a **campagna lunghissima**, con il giro di Candy Crush Saga (voli brevi, un obiettivo, stelle,
> mappa che sale, voglia di fare «ancora uno») e l'azione di Metal Slug (varietà continua, nemici con carattere, mezzi boss, prigionieri, armi
> che cambiano il volo). Quello che si guadagna volando serve a trasformare i propri aerei, come in Need for Speed, e gli aerei così preparati
> si usano anche nelle battaglie singole.
>
> **Metodo.** Leggi il contesto che ti serve e niente di più. Scrivi prima la prova che fallisce, poi il codice. Guarda sempre il risultato nel
> gioco avviato, in volo, accanto a quello che c'era già. Prendi da solo le decisioni che si possono annullare e scrivile. Fermati solo davanti a
> un passo che non si annulla.
>
> **Risultato.** Una pull request verificata, con foto prese dal gioco, difficoltà misurata e documenti aggiornati. «Fatto» vuol dire provato.

## 2. Che cosa ha chiesto Davide

| # | Richiesta (parole sue, abbreviate) | Come si capisce che è soddisfatta |
|---|---|---|
| R1 | «alcuni modelli di avversari sembrano fatti di cartone e non hanno quella fisionomia 3D» | nessun nemico piatto: vale il controllo della sezione 5 su **tutti** gli sprite in gioco |
| R2 | «non farlo mai più» | la regola è scritta, e una prova automatica ferma chi la viola |
| R3 | «anche il prigioniero sembra fatto in PowerPoint» | prigioniero e gabbia rifatti con lo stesso volume dei mezzi buoni |
| R4 | «il gioco ha una sua armonia perfetta» | quello che già piace (quadri, menu, aerei) non si rifà: si porta il resto a quel livello |
| R5 | «una campagna lunghissima di quadri (modello Candy Crush Saga e Metal Slug)» | 200 voli, tutti diversi per luogo, luce, obiettivo e nemici, con mappa e stelle |
| R6 | «in base al punteggio personalizzare altamente gli aerei, modello Need for Speed» | officina con aspetto e prestazioni, aperta dal punteggio fatto nei voli |
| R7 | «gli aerei sbloccati nella campagna li può usare nelle battaglie singole, tipo zombi o altro» | un aereo guadagnato e modificato si sceglie in ogni modalità, di oggi e future |
| R8 | «voglio che questo gioco diventi uno standard» | regole chiare, misurate, che un altro sviluppatore può riusare |

## 3. Vincoli che valgono per tutti

**Prodotto**
- Telefono per primo (Safari su iPhone), poi tablet e PC. Un dito basta per tutto.
- Gioco per ragazzi. Niente nazioni nemiche, simboli storici, persone vere. Il nemico è la Black Tide e dietro c'è Octopus (`CAMPAGNA.md`).
- Testi nel gioco in **inglese**; commenti, documenti e messaggi a Davide in **italiano** semplice.
- Niente messaggi a tutto schermo: parlano i personaggi, poco e in certi momenti.
- Niente trucchi da gioco a pagamento: nessuna attesa, vita a tempo, acquisto o premio a caso comprabile. Di Candy Crush si prende il ritmo, non la cassa.
- Difficoltà in crescendo, una novità alla volta. Dopo un volo difficile ne viene uno facile.

**Tecnica**
- Godot 4.8, renderer Compatibility, GDScript tipizzato, solo 2D. Nessuna libreria nuova, costo zero.
- Peso: non più di 4 MB prima del menu, il primo volo non cresce, circa 1 MB in più al massimo per capitolo.
- I salvataggi esistenti si leggono sempre. I numeri usati come chiave non si cambiano.
- Repository pubblico: niente chiavi, indirizzi o dati di persone. Ogni risorsa di altri in `CREDITI.md`.
- Mai togliere o addolcire una prova per farla passare.

## 4. Il giro del gioco

```
mappa della saga ──► obiettivo in una riga ──► volo di circa un minuto ──► gran finale ──► stelle e punti
      ▲                                                                                        │
      └──── nuovo luogo, nuovo aereo ◄──── officina: pezzi e livree aperti dal grado ◄─────────┘
                                                  │
                                                  └──► gli stessi aerei negli zombie e nelle battaglie future
```

Tre valute, ognuna con un compito solo:

| Che cosa | Da dove viene | A che cosa serve | Si può perdere? |
|---|---|---|---|
| **Stelle** (1-3 a volo, 600 in tutto) | obiettivo e soglie di punti | aprire la mappa: per andare avanti ne basta una a volo | mai |
| **Grado** | la somma dei punti di tutte le partite | aprire livree, colori e pezzi dell'officina: niente da pagare | mai |
| **Monete** | raccolte in volo, in ogni modalità | comprare i quattro potenziamenti dell'hangar, come oggi | si spendono |

## 5. Lavoro A: grafica, niente più cartone

**Compito.** Trovare ogni sprite piatto, rifarlo con volume, impedire che ne entrino altri.

**La regola del volume**, obbligatoria per ogni immagine che si vede in volo:
1. **Una luce sola**, in alto a sinistra, la stessa di aerei e terreno. Le facce opposte sono in ombra e si leggono.
2. **Almeno tre livelli di tono** per ogni massa: luce, mezza tinta, ombra. Un colore pieno con un contorno è vietato.
3. **Spessore visibile**: fianchi, bordi smussati, pezzi che stanno sopra altri pezzi e ci fanno ombra.
4. **Materia**: metallo, pelle, tela, roccia si distinguono da riflesso, usura e grana, non dal colore.
5. **Ombra a terra** coerente con quota e luce.
6. **Stessa densità di dettaglio** degli aerei dei piloti alla misura vera in campo. Si giudica lì, non ingrandito.
7. **Si muove** con il suo peso (`NEMICI.md`): niente sagome ferme.

**Metodo.** Foto di tutti i nemici alla misura di gioco, sullo sfondo vero, accanto a un aereo buono. Chi stona si rifà partendo da un volume
modellato e illuminato (`strumenti/bestiario`, `strumenti/sprite`), non ridipingendo il piatto.

**Vietato.** Sagome vettoriali, sfumature uniformi, contorni neri pieni, icone, disegni visti di fronte in un gioco visto dall'alto.

**Accettazione.** Tavola prima/dopo dal gioco avviato; prova automatica che misura i toni in ogni sprite e fallisce se è piatto; regola in
`CONTRATTO-ASSET.md`; nessun nome, misura o comportamento cambiato, così la difficoltà resta quella.

## 6. Lavoro B: la campagna lunghissima

> **Superato il 23/12/2026.** Provati i voli brevi, Davide ha chiesto pochi quadri per posto, più lunghi, di tipi diversi e con un senso nella storia.
> Vale `SORTITE.md`: 50 quadri. Numeri, durate, soglie e la decina di questa sezione restano solo come storia del progetto.

**Compito.** Portare le sortite dal solo capitolo 1 a tutta la campagna: **200 voli = 4 capitoli × 5 luoghi × 10 voli**.

### 6.1 I luoghi
| Capitolo | Voli | Luoghi, in ordine |
|---|---|---|
| 1 Pacific | 1-50 | Coral Sea, Port Moresby, isola della giungla (`guadalcanal`), Ring of Fire, Midway |
| 2 Mutation | 51-100 | Toxic Bay, Mutant Jungle, Glacier, stretto dei relitti (`ironbottom_sound`), Dead Fleet |
| 3 Machines | 101-150 | Scrap Desert, isole gelate (`aleutians`), Ruined City, The Moon, Machine Core |
| 4 Invasion | 151-200 | Alien Shore, arcipelago in fiamme (`santa_cruz`), capo della notte (`cape_esperance`), Deep Space, Hive World |

Ogni capitolo finisce con il boss della sua storia. I cinque luoghi in più usano scenari già disegnati e finora fermi nel progetto: nuova varietà senza immagini nuove da inventare.

### 6.2 Perché due voli non si somigliano
Ogni volo combina: **tratto di mappa** diverso, **luce** (alba, giorno, tramonto, notte, tempesta), **obiettivo**, **nemici**, **regola speciale**.

Obiettivi: squadriglie, monete, un nemico preciso, due nemici insieme, abbattimenti, massi, serie di colpi, gabbie, scorta, difesa, arrivare in
fondo, mezzo boss, boss. Regole speciali, alla Metal Slug: armi al massimo dal decollo, carico di bombe, carico di missili.

### 6.3 La decina di ogni luogo
| Volo | Ruolo | Impegno |
|---|---|---|
| 1 | presenta il luogo e un nemico | facile |
| 2 | ricchezza: monete o massi | facile |
| 3 | caccia a un nemico preciso | medio |
| 4 | regola speciale: ci si sente fortissimi | facile |
| 5 | mezzo boss: ritorna un boss già battuto, più corto | medio |
| 6 | respiro, con serie o squadriglie | facile |
| 7 | salvataggio: gabbie, scorta o difesa | medio |
| 8 | due obiettivi insieme | medio |
| 9 | assedio: il volo che si racconta agli amici | difficile |
| 10 | boss del luogo | boss |

### 6.4 Regole
- 30-65 secondi, fino a 80 contro un boss. Raggiunto l'obiettivo si vince **subito**, e ciò che si è risparmiato diventa punti.
- Quantità e soglie non si scrivono a occhio: le propone il programma di taratura, facendo volare un giocatore simulato.
  Bersagli: volo facile vinto almeno 9 volte su 10 da un principiante; difficile 5-8 su 10 da un giocatore medio; terza stella 1 volta su 4 circa.
- La mappa sale in verticale, un luogo dopo l'altro, con il sentiero dei voli sopra il terreno vero visto dall'alto. Si apre sul prossimo volo.
- La storia già scritta (capitoli, personaggi) accompagna la saga negli stessi punti.
- La campagna di prima resta nel menu, con i suoi salvataggi, come volo lungo per chi vuole la maratona.

**Accettazione.** 200 voli tutti vincibili e misurati; due voli dello stesso luogo mai con stesso tratto, luce e obiettivo; stelle e numeri salvati; mappa
usabile con dito, tastiera e controller su sei formati; foto di almeno un volo per luogo.

## 7. Lavoro C: l'officina

**Compito.** Personalizzare gli aerei a fondo, aspetto e prestazioni, e usarli ovunque.
- **Aspetto**: colore base e secondario, disegni, finitura (opaca, lucida, cromata, vissuta), traccianti e scie. La vernice segue una mappa cotta sul
  modello 3D, quindi luci, ombre e lamiere restano: si tinge la materia, non la si copre. Si vede **subito** sull'aereo che gira nell'hangar e
  identico in volo.
- **Assetto**: regolazioni per aereo, ognuna dà una cosa e ne costa un'altra, così non esiste l'aereo migliore. L'effetto si legge in barre prima e
  dopo. I quattro potenziamenti a monete restano come sono, e valgono quelli già comprati.
- **Apertura**: il grado apre i pezzi, l'avanzamento nella campagna apre gli aerei. Il primo pezzo arriva entro i primi due voli.
- **Battaglie singole**: una scelta dell'aereo comune a tutte le modalità; una modalità nuova la riceve senza lavoro in più.
- **Equilibrio**: un aereo al massimo rende la campagna più comoda, non inutile. Tetto complessivo di circa +35% di danno e +2 di corazza sul modello
  di serie, misurato con il giocatore simulato ai voli 50, 100, 150 e 200.

### 7.1 Il contratto tra campagna e officina
La campagna fornisce, l'officina legge. Nessuno dei due scrive nei dati dell'altro.

| Nome | Che cosa dà | Di chi è |
|---|---|---|
| `Profile.missions_cleared()` | quanti voli **diversi** della saga sono stati vinti, da 0 a 200 | campagna |
| `Profile.sortie_stars[id]`, `sortie_best[id]`, `sortie_total()` | stelle e punti migliori di ogni volo; stelle in tutto | campagna |
| `Profile.career` | punti sommati in ogni partita di ogni modalità, voli della saga compresi: da qui il grado | officina |
| `Profile.fleet`, `Profile.garage` | aerei aperti; aspetto e assetto di ognuno | officina |
| `Upgrades.fitted(pilota, …)` | la scheda dell'aereo pronta per il volo, uguale in ogni modalità | officina |

**Misure per tarare.** Un volo vale di solito 8.000-20.000 punti, uno molto affollato fino a 40.000; la saga intera, una volta sola, circa tre milioni.

**Aerei.** Chi ha già un salvataggio li tiene tutti. Chi è nuovo parte con tre (Vega, Marco, Kofi) e ne vince uno a questi voli: 5, 10, 20, 35, 50, 65,
80, 100, 120, 140, 160, 180. Fitti all'inizio, poi uno ogni due luoghi.

## 8. Verifica e consegna

**Chi tocca che cosa** (per non pestarsi i piedi)
| Lavoro | File suoi | Non tocca |
|---|---|---|
| A grafica | `assets/enemies/`, `assets/zombies/`, gabbie e prigioniero, `strumenti/` | regole, copioni, menu |
| B campagna | `scripts/sorties/`, `scripts/campaign/`, schermate `sortie*`, mappa, menu principale, luci degli scenari | sprite, hangar |
| C officina | `scripts/services/upgrades.gd`, hangar e officina, disegno dell'aereo del giocatore, scelta dell'aereo nelle modalità | copioni, mappa |

`Profile` è in comune: ognuno aggiunge solo le sue righe, con la sua prova.

**Ordine.** A parte subito e da solo. B pubblica per primo le funzioni del contratto, poi i voli. C lavora sul contratto senza aspettare i voli.
Tutto confluisce nel ramo di integrazione, poi in una sola pubblicazione.

**Prima di dire «fatto»**
1. Prova automatica nuova, vista fallire e poi passare.
2. Tutte le prove di `godot/CLAUDE.md` verdi, compresi i pacchi della versione web.
3. Foto dal gioco avviato, guardate, su telefono verticale e schermo largo.
4. Difficoltà misurata e scritta, se il lavoro la può cambiare.
5. Peso del web confrontato con prima.
6. Documenti aggiornati; pull request con ciò che è stato provato e, separato, ciò che **non** è stato provato.

**Resoconto di ogni lavoro**: che cosa cambia per chi gioca, file toccati, prove con il risultato, limiti rimasti. Mezza pagina.

## 9. Domande aperte per Davide
Nessuna ferma il lavoro: accanto c'è la scelta fatta intanto.
| Domanda | Scelta di partenza |
|---|---|
| 200 voli bastano come «lunghissima»? | 200; aggiungere un luogo vuol dire altri 10 voli e una riga nella tabella |
| Gli aerei, oggi tutti aperti, vanno conquistati? | sì, come da R7, ma chi ha già giocato li tiene tutti |
| La campagna di prima resta? | sì, come maratona |
| Classifica del sito per la saga? | no, finché non lo chiede |

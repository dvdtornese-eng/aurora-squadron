# L'officina

Richiesta di Davide del 23/12/2026: in base al punteggio si personalizzano «altamente» gli aerei, sul modello di Need for Speed, e gli aerei
aperti nella campagna si usano anche nelle battaglie singole (zombie e quelle che verranno). Il resto è scelta di Claude, modificabile.

## Che cosa si fa
- Dall'hangar, **Workshop**: livrea, secondo colore, disegno, finitura, traccianti, scie e assetto, per ogni aereo. L'aereo dell'hangar cambia subito,
  e vola uguale in ogni modalità; la vernice si vede anche nel menu, nella caduta e nel finale.
- Un pezzo chiuso si può provare addosso all'aereo, ma non resta.

## Che cosa apre che cosa
- **Il grado** (12) apre i pezzi e viene dai punti di tutta la carriera (`Profile.career`): si sommano campagna, voli brevi e zombie, anche uscendo
  dalla pausa. Niente monete: quelle restano per i quattro potenziamenti (`Upgrades`), che non cambiano.
- **I voli vinti** (`Profile.missions_cleared()`) aprono gli aerei: chi comincia ha Vega, Marco e Kofi; gli altri ai voli 5, 10, 20, 35, 50, 65, 80,
  100, 120, 140, 160 e 180 (`Garage.FLEET_AT`). Chi aveva un salvataggio prima dell'officina li tiene tutti, e la sua carriera parte dai punti
  già registrati.

## Assetto
Tre regolazioni da −2 a +2. Ognuna dà una cosa e ne costa un'altra, così non esiste l'aereo migliore: **engine** (velocità contro cadenza),
**guns** (cadenza contro potenza), **frame** (bersaglio piccolo contro calamita). La corazza non cambia. Il danno al secondo, con i potenziamenti a
monete al massimo (+24%) e il motore tutto dalla parte della cadenza (meno velocità), arriva al +34%, entro il tetto di +35%
(`tests/prova_officina.gd`). La difficoltà con il giocatore simulato non è stata rimisurata: chi non tocca l'assetto vola come prima.

## La vernice
Non si tinge lo sprite a caso. `strumenti/sprite/mappe.py` rifà ogni scatto dello stesso modello 3D, dalla stessa camera, scrivendo per ogni
pixel **dove** sta sul modello (R, G) e **che cosa** è (B = vernice di base, A = rifinitura). Insegne, scritte, vetri, metallo e motore hanno
zero e restano com'erano. Il gioco (`shaders/view/paint.gdshaderinc`) cambia la tinta e tiene la luce del rendering: ombre e lamiere restano.
I disegni sono calcolati sul punto del modello, quindi girano con l'aereo.

- Le mappe stanno in `assets/paint/`: volo, tonneau, pezzi, hangar (a metà misura) e menu. Sul web c'è un pacco `paint_<aereo>` per aereo, scaricato
  solo se è ridipinto o lo si guarda in officina: chi non tocca niente non scarica niente.
- Un aereo nuovo, o un modello cambiato: `python strumenti/sprite/mappe.py <modulo>` (circa un minuto e mezzo), poi `godot --import`. I file
  `.import` delle mappe devono restare senza perdita, senza mipmap e con `process/fix_alpha_border=false`: l'alfa è un dato.

## Aggiungere un pezzo
Una riga in `Garage` (`COLORS`, `PATTERNS`, `FINISHES`, `TRACERS`, `TRAILS`). Un disegno o una finitura nuovi vogliono anche il loro ramo nello
shader, nello stesso ordine dell'elenco.

## Prove
`res://tests/prova_officina.gd` (pochi secondi). Non provato: telefono vero, peso della vernice in volo su un telefono vero.

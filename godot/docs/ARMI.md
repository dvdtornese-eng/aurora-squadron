# Armi raccolte e mosse speciali

Richiesta di Davide del 23/12/2026: più lavoro, ambizioso e fatto bene. Armi nuove e ben diverse, una mossa per pilota, colpi che si sentono.

## Armi a tempo (`scripts/combat/arsenal.gd`)
**Nella campagna sono premi**: si vincono finendo certi quadri e si sommano a quelle di prima (`Ladder`, tabella in `SORTITE.md`, «La scala»).
Gli zombie le hanno tutte. Arrivano in una cassa col paracadute: la prima dopo 9 secondi di volo, poi ogni 38-48 nel primo capitolo e fino a 24-34
nell'ultimo. Durano 12 secondi per la durata del pilota, un terzo in più col premio LONGER WEAPONS. Crescono con il livello del cannone. Nel tratto inceppato (`Twist.JAM`) sparano come sempre: rallenta solo il cannone (`Twist.JAM_FIRE`), e nessun aereo resta mai muto.

| Arma | Che cosa fa |
|---|---|
| SOLAR LASER | raggio continuo che attraversa la colonna, si ferma sul boss |
| DRAGON FLAME | fiammata corta e larga, il danno più alto, bisogna avvicinarsi |
| TESLA COIL | fulmini che saltano da un nemico all'altro (fino a quattro), senza mirare |
| THUNDER ROCKETS | razzi pesanti che scoppiano in un raggio largo |
| WINGMEN | due gregari ai fianchi, quattro col premio FOUR WINGMEN; le mitragliatrici dell'aereo restano |

## Mosse speciali (`scripts/combat/specials.gd`)
La carica parte a metà, sale abbattendo (circa 30 nemici piccoli) e col boss. Comando: pulsante SPECIAL, tasto C o V, triangolo o R1,
tasto centrale del mouse. Durante la mossa (tranne il tempo rallentato) l'aereo non si ferisce.

| Mossa | Che cosa fa | Piloti |
|---|---|---|
| `lance` | colonna di luce larga che segue l'aereo e cancella i colpi | zyx, sora |
| `strike` | la squadriglia risale lo schermo bombardando | vega, archie, mei, misha |
| `storm` | fulmini sui nemici per tre secondi | marco, arjan |
| `chrono` | nemici e colpi a tre decimi, fuoco più fitto per sei secondi | aiko, ooma, colette |
| `swarm` | trentasei razzi a ricerca | rafael, greta |
| `nova` | onda d'urto che spazza i colpi, poi scudo | kofi, marsh |

## Per chi disegna e per chi fa i suoni
La simulazione dice che cosa succede; disegno e suono stanno fuori.

- Segnali di `Sim`: `weapon_taken(id)`, `weapon_ended(id)`, `rockets_fired`, `wings_fired`, `rocket_burst(at, radius)`, `zap(path)`,
  `special_ready`, `special_used(kind, title)`, `special_ended(kind)`; restano `impact`, `explosion`, `missiles_launched`.
- Stato da leggere a ogni fotogramma: `weapon`, `weapon_t`/`weapon_time`, `beam_end` (quota in cima al raggio), `Arsenal.wingmen(s)`,
  `Missile.heavy`, `special_t`/`special_time`, `pilot.special`, `Specials.strike_y(s)`, `Specials.nova(s)` (x, y, raggio), `charge`.
- Il raggio del laser parte dal muso (`player.y - 20`), largo `Arsenal.LASER_HALF`; quello di `lance` largo `Specials.LANCE_HALF`, fino in cima.
- La fiammata: dal muso, lunga `Arsenal.FLAME_RANGE`, mezza larghezza da `FLAME_NEAR` a `FLAME_FAR`.
- Casse: bonus di tipo `wpn_<arma>` (`Arsenal.weapon_of`), con lettera e colore in `Arsenal.LETTERS` e `COLORS`.

## Prove
`res://tests/prova_arsenale.gd`: casse, ogni arma e ogni mossa.

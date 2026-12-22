class_name VfxLayer
extends Resource
## Uno strato di un effetto: quante particelle, dove nascono, come si muovono.
## Le misure sono in unità logiche del gioco (campo 360×640) e in secondi.

enum Field { FLIPBOOK, SPARK, DEBRIS, FLASH, RING, DECAL }
## Strati di flipbook_light.webp, nello stesso ordine di tools/vfx/bake_flipbooks.py.
enum Book { FIREBALL_A, FIREBALL_B, FIREBALL_MEGA, DUST, SMOKE, WATER }
enum Flash { GLOW, STAR, MUZZLE, CORE }
enum Ring { SHOCK, FOAM, DUST }
enum Mark { SCORCH, PATCH }

@export var field: Field = Field.FLIPBOOK
## Variante dentro il campo: Book, Flash, Ring o Mark. Per i detriti e le scintille non conta.
@export var kind: int = 0
## Se > 0 ogni particella sceglie a caso fra kind e kind + kind_spread.
@export var kind_spread: int = 0

@export_group("Quantità e tempo")
@export_range(0, 128) var count: int = 1
## Ritardo della nascita (minimo, massimo).
@export var delay: Vector2 = Vector2.ZERO
@export var life: Vector2 = Vector2(0.8, 1.0)
## 0 = sempre, 1 = da qualità media, 2 = da alta, 3 = solo ultra.
@export_range(0, 3) var min_quality: int = 0
## Falso per gli strati che danno la forma all'effetto: non si diradano mai.
@export var can_thin: bool = true

@export_group("Forma e moto")
## Raggio (o spessore, per le scintille) alla nascita: minimo e massimo.
@export var size: Vector2 = Vector2(10, 12)
## Raggio finale = raggio iniziale × growth.
@export var growth: float = 1.6
@export var speed: Vector2 = Vector2.ZERO
@export var drag: float = 3.0
## Distanza massima dal centro alla nascita.
@export var spread: float = 0.0
## Apertura in gradi attorno alla direzione dell'effetto; 360 = tutto intorno.
@export_range(0.0, 360.0) var cone: float = 360.0
## Distribuisce le direzioni a raggiera invece che a caso.
@export var even: bool = false
## Parte della velocità del bersaglio che la particella conserva.
@export_range(0.0, 1.0) var inherit: float = 0.35

@export_group("Aspetto")
@export var color: Color = Color.WHITE
## Seconda tinta: ogni particella sta a caso fra le due.
@export var color_b: Color = Color.WHITE
## Flipbook: calore. Anelli: spessore. Scintille: secondi di scia. Detriti: giri al secondo.
@export var param: float = 1.0
## Flipbook: opacità del fumo.
@export_range(0.0, 1.0) var opacity: float = 1.0
## Rotazione casuale massima in radianti. I flipbook illuminati restano sotto 0.4 per non girare la luce.
@export var spin: float = 0.35

@export_group("Scia")
## Sbuffi di fumo lasciati lungo il percorso della particella (detriti in fiamme).
@export_range(0, 16) var trail_puffs: int = 0
@export var trail_size: float = 5.0
@export var trail_heat: float = 0.0

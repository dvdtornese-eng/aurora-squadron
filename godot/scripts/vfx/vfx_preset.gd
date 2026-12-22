class_name VfxPreset
extends Resource
## Ricetta di un effetto completo: strati, risposta della camera, onda d'urto e reazioni a catena.

@export var id: StringName
@export var layers: Array[VfxLayer] = []
## Disegnato sotto gli aerei (mezzi a terra, navi, acqua) invece che sopra.
@export var on_ground: bool = false
## 0..1: gli effetti sotto questa soglia di importanza si diradano per primi quando la scena è affollata.
@export_range(0.0, 1.0) var priority: float = 0.5

@export_group("Camera e tempo")
@export_range(0.0, 1.0) var shake: float = 0.0
@export_range(0.0, 0.12) var hit_stop: float = 0.0
@export var flash: Color = Color(1, 0.97, 0.9, 0.0)

@export_group("Onda d'urto e luce")
## Raggio in unità logiche; 0 = nessuna deformazione dello schermo.
@export var shockwave_radius: float = 0.0
@export var shockwave_strength: float = 0.0
@export var light_radius: float = 0.0
@export var light_energy: float = 0.0
@export var light_color: Color = Color(1.0, 0.62, 0.28)
@export var light_time: float = 0.35

@export_group("Catena")
## Effetti secondari sparsi nel tempo e nello spazio (boss, navi, depositi).
@export var chain: Array[StringName] = []
@export var chain_count: int = 0
@export var chain_time: float = 1.0
@export var chain_radius: float = 0.0
## Effetto finale, al termine della catena.
@export var finale: StringName

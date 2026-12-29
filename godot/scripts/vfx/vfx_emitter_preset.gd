class_name VfxEmitterPreset
extends Resource
## Effetto continuo agganciato a un oggetto: fumo dei danni, fiamme, scia dei razzi, vapore alle estremità alari.

@export var id: StringName
@export var layers: Array[VfxLayer] = []
## Emissioni al secondo di ogni strato (stesso ordine di layers).
@export var rates := PackedFloat32Array()
@export var on_ground: bool = false

@export_group("Nastro")
## Larghezza del nastro continuo dove nasce; 0 = nessun nastro.
@export var ribbon_width: float = 0.0
## Larghezza in fondo rispetto a dove nasce: sotto 1 si assottiglia (vapore), sopra 1 si apre (fumo).
@export var ribbon_tail: float = 0.25
@export var ribbon_time: float = 0.5
@export var ribbon_color: Color = Color(1, 1, 1, 0.5)
## Disegno del nastro; vuoto = tinta unita.
@export var ribbon_shader: Shader

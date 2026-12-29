class_name VfxTracerStyle
extends Resource
## Aspetto di un tipo di proiettile. Solo grafica: la zona di contatto resta quella del gioco.

@export var id: StringName
@export var color: Color = Color(1.0, 0.8, 0.35)
## Mezza larghezza, alone compreso, in unità logiche.
@export var width: float = 3.0
## Lunghezza della scia rispetto alla larghezza; 1 = sfera.
@export var stretch: float = 5.0
## 0 = colpo normale; 1 = potenziato: linea più grossa, alone più forte e schegge di fuoco lungo la coda.
@export_range(0.0, 1.0) var richness: float = 0.0

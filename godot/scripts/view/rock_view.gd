class_name RockView
extends ActorView
## Un masso dei quadri bonus: rotola passando da una posa all'altra, con l'ombra lontana sotto. Le pose le fa strumenti/arte/rocce.py.

const SHADOW_OFFSET := Vector2(13.0, 21.0)
## Raggio del sasso nell'immagine, in unità, per farlo grande quanto la sua collisione.
const PICTURE_RADIUS := 24.0

var _rock: Enemy


func setup(e: Enemy, shadow_layer: Node2D) -> RockView:
	_rock = e
	var entry := SpriteLibrary.get_entry(e.id)
	add_shadow(entry, shadow_layer)
	sprite = make_sprite(entry, self)
	for s: Sprite2D in [sprite, shadow]:
		s.scale *= e.r / PICTURE_RADIUS
	update()
	return self


func update() -> void:
	position = Vector2(_rock.x, _rock.y)
	shadow.position = position + SHADOW_OFFSET
	sprite.frame = int(fposmod(_rock.phase + _rock.t * _rock.sway, 1.0) * sprite.hframes) % sprite.hframes
	shadow.frame = sprite.frame


## Un sasso non fa fumo e non brucia.
func show_damage(_health: float, _reach: float) -> void:
	pass

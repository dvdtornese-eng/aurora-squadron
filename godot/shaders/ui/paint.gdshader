shader_type canvas_item;
// La stessa vernice sulle immagini dei menu: aereo dell'hangar e aereo in virata.
#include "res://shaders/view/paint.gdshaderinc"

varying flat vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(repaint(c.rgb, UV), c.a) * v_tint;
}

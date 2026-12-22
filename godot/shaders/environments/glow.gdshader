shader_type canvas_item;
render_mode blend_add, unshaded;
// Luci del villaggio, della base e degli incendi. UV: -1..1 dentro l'alone. COLOR.a = tipo: 0 finestra, .33 luce di pista, .66 fuoco di villaggio, 1 incendio.
#include "scenery.gdshaderinc"
uniform vec2 origin;
uniform float power = 0.0;
uniform float height = 4.0;
varying float v_flicker;
varying vec2 v_world;

void vertex() {
	v_world = origin + VERTEX;
	float phase = dot(floor(v_world / 90.0), vec2(1.7, 2.9));
	float fire = step(0.5, COLOR.a);
	v_flicker = 1.0 - fire * (0.22 + 0.16 * sin(clock * 11.0 + phase * 5.0) + 0.12 * sin(clock * 23.0 + phase * 9.0));
	VERTEX = project(v_world, height);
}

void fragment() {
	float r = length(UV);
	float a = pow(max(1.0 - r, 0.0), 2.4) + 0.9 * (1.0 - smoothstep(0.02, 0.13, r));
	COLOR = vec4(COLOR.rgb * a * power * v_flicker, 1.0);
}

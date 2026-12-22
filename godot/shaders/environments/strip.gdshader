shader_type canvas_item;
// Strade, piste e ferrovie: nastri con texture ripetuta lungo l'asse di marcia.
#include "scenery.gdshaderinc"

uniform sampler2D strip_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D map_a : filter_linear, repeat_enable;
uniform vec2 origin;
uniform float map_length = 8192.0;
uniform float side = 1.0;               // -1 nei giri di mappa specchiati
varying vec2 v_world;

void vertex() {
	v_world = origin + vec2(VERTEX.x * side, VERTEX.y);
	float g = textureLod(map_a, vec2(VERTEX.x / 1024.0 + 0.5, 1.0 - VERTEX.y / map_length), 0.0).g;
	VERTEX = project(v_world, hills(g));
}

void fragment() {
	vec4 c = texture(strip_tex, UV);
	COLOR = vec4(finish(c.rgb, 1.0, v_world, 1.0), c.a * smoothstep(0.0, 1.0, COLOR.a) * smoothstep(10.0, 30.0, sea_margin(v_world)));
}

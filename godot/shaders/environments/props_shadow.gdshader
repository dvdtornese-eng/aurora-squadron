shader_type canvas_item;
// Ombre portate degli oggetti: stessa maglia dei props, atlante a un solo canale.
#include "scenery.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 origin;
uniform vec4 shadow_color : source_color = vec4(0.03, 0.07, 0.14, 0.46);
varying vec2 v_world;

void vertex() {
	v_world = origin + VERTEX;
	VERTEX = project(v_world, COLOR.r * 255.0);
}

void fragment() {
	float s = texture(atlas, UV).r;
	COLOR = vec4(mix(shadow_color.rgb, haze_color, haze), s * shadow_color.a * (1.0 - 0.6 * cloud_shadow * cloud_cover(v_world)) * (1.0 - flash * 0.5));
}

shader_type canvas_item;
// Oggetti dello scenario, una maglia per tratto di mappa. VERTEX = angolo dello sprite rispetto all'origine del tratto, in unita'.
// COLOR: r quota a terra /255, g altezza /255, b dondolio, a 1 = all'asciutto, 0 = sott'acqua.
#include "scenery.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 origin;                    // posizione di mondo del tratto
uniform vec3 underwater = vec3(0.10, 0.40, 0.46);
uniform vec3 plant_tint = vec3(1.0);

varying vec2 v_world;
varying float v_dry;
varying float v_plant;

void vertex() {
	float ground = COLOR.r * 255.0; float tall = COLOR.g * 255.0;
	v_world = origin + VERTEX;
	v_dry = COLOR.a; v_plant = step(0.01, COLOR.b);
	vec2 sway = vec2(sin(clock * 1.3 + v_world.x * 0.021 + v_world.y * 0.017), cos(clock * 1.1 + v_world.y * 0.023)) * COLOR.b * 2.2;
	VERTEX = project(v_world, ground + tall * 0.6) + sway;
}

void fragment() {
	vec4 c = texture(atlas, UV);
	c.rgb *= mix(vec3(1.0), plant_tint, v_plant);
	c.rgb = mix(underwater, c.rgb, mix(0.42, 1.0, v_dry));
	COLOR = vec4(finish(c.rgb, 1.0, v_world, v_dry * 0.6), c.a * mix(0.75, 1.0, v_dry));
}

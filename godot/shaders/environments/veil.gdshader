shader_type canvas_item;
// Velo di foschia o nubi basse fra terra e aerei: due strati a velocita' diverse.
#include "scenery.gdshaderinc"
uniform float amount = 0.0;
uniform vec3 color = vec3(0.86, 0.91, 0.95);
uniform float height = 90.0;
uniform vec2 wind = vec2(10.0, -6.0);
varying vec2 v_p;

void vertex() { v_p = vec2(VERTEX.x - view_size.x * 0.5, view_size.y * 0.5 - VERTEX.y); }

void fragment() {
	vec2 a = cam + v_p / (1.0 + height * persp) + wind * clock;
	vec2 b = cam + v_p / (1.0 + height * 2.1 * persp) + wind * clock * 1.6;
	float n = texture(veil_tex, a * vec2(1.0, -1.0) / 819.2).b * 0.62 + texture(veil_tex, b.yx / vec2(-585.14286, 585.14286)).g * 0.55 + texture(veil_tex, b * vec2(1.0, -1.0) / 256.0).a * 0.16;
	float k = smoothstep(0.42, 1.05, n + amount * 0.34) * amount;
	COLOR = vec4(color * (1.0 + flash * 0.9), clamp(k, 0.0, 0.85));
}

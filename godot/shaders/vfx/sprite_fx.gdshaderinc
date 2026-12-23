// Da mettere sugli sprite di aerei, navi e boss: lampo di colpo, danni progressivi, dissoluzione.
// I parametri sono per istanza: un solo materiale condiviso da tutti gli sprite, nessuna copia.
instance uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float damage : hint_range(0.0, 1.0) = 0.0;     // 0 integro, 1 distrutto
instance uniform float burn : hint_range(0.0, 1.0) = 0.0;       // dissoluzione con bordo incandescente
uniform vec3 flash_color : source_color = vec3(1.0, 0.97, 0.9);
uniform float noise_scale = 9.0;
uniform vec4 rim : source_color = vec4(0.62, 0.80, 1.0, 0.0);    // luce di luna sul bordo: di notte stacca le sagome dal mare
const vec2 MOON = vec2(-0.55, -0.83);                            // da dove arriva, sullo schermo
varying flat vec2 v_moon;
#ifdef PAINTED
#include "res://shaders/view/paint.gdshaderinc"
varying flat vec4 v_tint;
#endif

void vertex() {
#ifdef PAINTED
	v_tint = COLOR;      // qui COLOR è solo la tinta del nodo, senza il foglio
#endif
	v_moon = normalize(vec2(dot(MODEL_MATRIX[0].xy, MOON), dot(MODEL_MATRIX[1].xy, MOON)));
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 c = COLOR;
#ifdef PAINTED
	c = texture(TEXTURE, UV);
	c.rgb = repaint(c.rgb, UV);
	c *= v_tint;
#endif
	if (damage + burn > 0.001) {
		float n = noise(UV * noise_scale) * 0.62 + noise(UV * noise_scale * 2.7 + 5.0) * 0.38;
		// A chiazze che si allargano: anche in fin di vita la livrea si riconosce.
		float soot = smoothstep(0.66 - damage * 0.30, 0.98 - damage * 0.40, 1.0 - n);
		c.rgb = mix(c.rgb, c.rgb * vec3(0.17, 0.15, 0.14), soot * step(0.001, damage) * 0.55);
		float ember = (1.0 - smoothstep(0.0, 0.06, abs(n - (0.12 + damage * 0.22)))) * smoothstep(0.55, 0.9, damage);
		c.rgb += vec3(1.0, 0.32, 0.05) * ember * (0.6 + 0.4 * sin(TIME * 9.0 + n * 40.0));
		float edge = n - burn * 1.15;
		c.rgb = mix(c.rgb, vec3(1.3, 0.55, 0.12), (1.0 - smoothstep(0.0, 0.12, edge)) * step(0.001, burn));
		c.a *= burn > 0.001 ? smoothstep(-0.02, 0.02, edge) : 1.0;
	}
	if (rim.a > 0.001) {
		float outside = 1.0 - texture(TEXTURE, UV + v_moon * TEXTURE_PIXEL_SIZE * 3.5).a;
		c.rgb = c.rgb * (1.0 + 0.45 * rim.a) + rim.rgb * rim.a * (0.035 + 0.75 * outside);
	}
	COLOR = vec4(mix(c.rgb, flash_color, hit_flash), c.a);
}

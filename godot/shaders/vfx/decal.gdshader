shader_type canvas_item;
// Segni che restano al suolo: bruciature con braci che si spengono, chiazze di schiuma e olio.
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;
#include "field.gdshaderinc"

varying flat vec4 v_color;
varying flat vec4 v_info;   // tipo, età, seme, età in secondi
varying vec2 v_p;

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // raggio, crescita, rotazione, tipo + seme
	float t = clamp(p.t, 0.0, 1.0);
	float radius = p.alive ? d.x * mix(1.0, d.y, 1.0 - exp(-5.0 * t)) : 0.0;
	float kind = floor(d.w + 0.001);
	// Disco al posto del quadrato: negli angoli il segno non arriva. La bruciatura sborda un poco oltre il raggio 1.
	v_p = UV.x > 0.5 ? vec2(0.0) : clamp(VERTEX * (kind < 0.5 ? 1.15 : 1.0) * 1.0196, -1.0, 1.0);
	VERTEX = vfx_to_layer(p.origin + vfx_rotate(v_p, d.z) * radius);
	v_info = vec4(kind, t, d.w - kind, p.age);
	v_color = COLOR;
}

void fragment() {
	float r = length(v_p);
	float s = v_info.z * 60.0;
	float n = vfx_fbm(v_p * 2.6 + s);
	float fine = vfx_fbm(v_p * 7.5 - s);
	float fade = 1.0 - smoothstep(0.7, 1.0, v_info.y);
	if (v_info.x < 0.5) {
		float spikes = vfx_noise(v_p / max(r, 0.01) * 4.0 + s);
		float a = (1.0 - smoothstep(0.05, 0.55 + 0.45 * spikes, r + (n - 0.5) * 0.5)) * mix(0.75, 1.0, fine);
		float ember = smoothstep(0.52, 0.72, fine) * (1.0 - smoothstep(0.1, 0.55, r)) * exp(-v_info.w * 1.1);
		a *= fade * v_color.a;
		COLOR = vec4(v_color.rgb * a + vfx_fire(ember * 0.9) * fade, a);
	} else {
		float cut = mix(0.30, 0.78, v_info.y);
		float a = smoothstep(cut, cut + 0.18, fine * 0.6 + n * 0.55) * (1.0 - smoothstep(0.45, 1.0, r + n * 0.25)) * fade * v_color.a;
		COLOR = vec4(v_color.rgb * a, a);
	}
}

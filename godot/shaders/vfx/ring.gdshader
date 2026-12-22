shader_type canvas_item;
// Anelli: fronte di pressione, schiuma sull'acqua, polvere radente.
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;
#include "field.gdshaderinc"

uniform vec3 sun_color = vec3(1.25, 1.15, 1.0);
uniform vec3 ambient_color = vec3(0.32, 0.38, 0.46);
varying flat vec4 v_color;
varying flat vec4 v_info;   // tipo, età, seme, spessore
varying vec2 v_p;

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // raggio iniziale, raggio finale, spessore relativo, tipo + seme
	float t = clamp(p.t, 0.0, 1.0);
	float kind = floor(d.w + 0.001);
	float ease = kind < 0.5 ? 1.0 - pow(1.0 - t, 3.0) : 1.0 - pow(1.0 - t, 2.0);
	float radius = p.alive ? mix(d.x, d.y, ease) : 0.0;
	VERTEX = vfx_to_layer(p.origin + p.velocity * p.age + VERTEX * radius);
	v_p = UV * 2.0 - 1.0;
	v_info = vec4(kind, t, d.w - kind, d.z);
	v_color = COLOR;
}

void fragment() {
	float r = length(v_p);
	float t = v_info.y;
	vec2 dir = v_p / max(r, 0.001);
	if (v_info.x < 0.5) {
		// Fronte di pressione: bordo esterno netto, coda interna morbida; quasi tutto additivo.
		float w = v_info.w * (1.0 - 0.6 * t);
		float patchy = 0.45 + 0.75 * vfx_noise(dir * 2.4 + v_info.z * 50.0);  // un cerchio perfetto sembrerebbe finto
		float front = smoothstep(0.985, 0.955, r) * smoothstep(0.955 - w, 0.965, r);
		float veil = smoothstep(0.98, 0.4, r) * smoothstep(0.0, 0.9, r) * 0.10;
		float i = (front * front * patchy + veil) * (1.0 - t) * (1.0 - t) * v_color.a;
		COLOR = vec4(v_color.rgb * i, i * 0.12);
	} else {
		float foam = v_info.x < 1.5 ? 1.0 : 0.0;
		float seed = v_info.z * 50.0;
		float n = vfx_fbm(dir * 3.2 + seed + r * 1.5);
		float fine = vfx_fbm(v_p * mix(5.0, 11.0, foam) + seed);
		float w = v_info.w * mix(0.8, 1.5, t);
		float edge = 0.93 - n * 0.16;
		float band = smoothstep(edge + 0.03, edge - 0.03, r) * smoothstep(edge - w, edge - w * 0.15, r);
		band += foam * 0.35 * smoothstep(edge - w * 1.1, edge - w * 1.6, r) * smoothstep(0.1, 0.5, r); // scia interna
		float cut = mix(0.12, 0.72, t);
		float a = band * smoothstep(cut, cut + 0.22, fine + (1.0 - t) * 0.25) * (1.0 - smoothstep(0.65, 1.0, t)) * v_color.a;
		vec3 lit = v_color.rgb * (ambient_color * 1.4 + sun_color * (0.45 + 0.5 * fine));
		COLOR = vec4(min(lit, vec3(1.0)) * a, a);
	}
}

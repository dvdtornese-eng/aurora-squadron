shader_type canvas_item;
// Traccianti e colpi. Allungati: linea sottile quasi bianca dentro un alone, con la coda che si spegne: nel rosso se la tinta è calda,
// nella tinta stessa se è fredda.
// Tondi (nemici): nucleo chiaro, corona colorata e contorno scuro, perché si leggano su ogni fondale.
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;

uniform float now = 0.0;
uniform float hdr_gain = 1.0;
varying flat vec4 v_color;
varying flat vec3 v_info;   // allungamento, seme, ricchezza
varying vec2 v_p;

void vertex() {
	VERTEX = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_p = UV * 2.0 - 1.0;
	v_info = INSTANCE_CUSTOM.xyz;
	v_color = COLOR;
}

vec4 orb(vec2 p, vec3 tint, float pulse) {
	float d = length(p);
	float core = 1.0 - smoothstep(0.20, 0.42, d);
	float body = 1.0 - smoothstep(0.44, 0.66, d);
	float halo = pow(max(1.0 - d, 0.0), 2.2) * 0.45 * pulse;
	float dark = (1.0 - smoothstep(0.80, 0.92, d)) * 0.88;      // anello scuro netto: non si confonde con monete e scoppi
	vec3 c = mix(tint * (halo + body), mix(tint, vec3(1.0), 0.85), core);
	return vec4(c, max(max(core, body), dark));
}

float gauss(float d, float w) {
	d /= w;
	return exp(-d * d);
}

vec4 streak(vec2 p, float len, vec3 tint, float rich, float seed, float pulse) {
	// Linea di luce: testa davanti (−Y), coda dietro. along va da 0 in testa a 1 in fondo.
	float along = clamp((p.y + len - 1.0) / (2.0 * (len - 1.0)), 0.0, 1.0);
	float d = length(vec2(p.x, p.y - clamp(p.y, 1.0 - len, len - 1.0)));
	float w = mix(1.0, 0.45, along) * (1.0 + 0.35 * rich);
	float fade = 1.0 - along;
	vec3 ember = tint * mix(vec3(0.7), vec3(1.0, 0.48, 0.16), clamp((tint.r - tint.b) * 2.0, 0.0, 1.0));
	float core = gauss(d, 0.13 * w) * (1.0 - smoothstep(0.25, 1.0, along));
	float body = gauss(d, 0.24 * w) * fade;
	float bloom = gauss(length(vec2(p.x, p.y + len - 1.0)), 0.42) * pulse;
	float halo = (gauss(d, 0.46) * fade * fade * (0.55 + 0.35 * rich) + bloom * 0.5) * (1.0 - smoothstep(0.7, 1.0, d));
	// Colpi potenziati: schegge di fuoco che si staccano e restano indietro lungo la coda.
	float cell = p.y * 1.3 - now * 14.0;
	vec2 h = fract(sin(vec2(floor(cell), floor(cell) + 57.0) * 12.9898 + seed) * 43758.5453);
	float chip = gauss(length(vec2(p.x - (h.x - 0.5) * 0.9, (fract(cell) - 0.5) * 0.5)), 0.11) * step(0.35, h.y);
	chip *= rich * smoothstep(0.05, 0.3, along) * fade;
	vec3 c = ember * halo + mix(tint, ember, smoothstep(0.1, 0.9, along)) * body + mix(tint, vec3(1.0), 0.88) * (core + chip);
	// L'alone copre un poco il fondale con la sua tinta calda: così la linea si legge anche su sabbia e schiuma.
	return vec4(c, clamp(core + chip + body * 0.8 + halo * 0.45, 0.0, 1.0));
}

void fragment() {
	float len = v_info.x;
	float pulse = 0.92 + 0.08 * sin(now * 40.0 + v_info.y * 30.0);
	vec4 c = len > 1.05 ? streak(vec2(v_p.x, v_p.y * len), len, v_color.rgb, v_info.z, v_info.y, pulse) : orb(v_p, v_color.rgb, pulse);
	COLOR = vec4(c.rgb * hdr_gain, c.a) * v_color.a;
}

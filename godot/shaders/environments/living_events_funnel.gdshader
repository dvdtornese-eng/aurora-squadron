shader_type canvas_item;
// Una fetta di tromba d'aria o marina (eventi a sorpresa): un anello di vortice visto di tre quarti, con la luce da sinistra in
// alto. Tante fette una sopra l'altra fanno il volume. INSTANCE_CUSTOM: x fase, y quota 0..1, z opacità.
render_mode unshaded;

uniform vec3 lit : source_color = vec3(0.86, 0.9, 0.93);
uniform vec3 dark : source_color = vec3(0.3, 0.38, 0.46);
uniform float clock = 0.0;

varying flat vec4 v_info;
varying flat vec4 v_tint;

void vertex() {
	v_info = INSTANCE_CUSTOM;
	v_tint = COLOR;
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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	// il rumore gira con il vortice, più in fretta vicino al centro: ne escono strisce a spirale
	float turn = clock * 4.2 + v_info.x - (1.0 - r) * 3.5;
	vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	float streak = noise(q * 3.2 + v_info.x * 7.0) * 0.65 + noise(q * 7.5 - v_info.x) * 0.35;
	float wall = smoothstep(0.25, 0.72, r) * (1.0 - smoothstep(0.72, 1.0, r));
	float core = (1.0 - r) * 0.32;
	float light = clamp(dot(p / max(r, 0.001), vec2(-0.75, -0.66)) * 0.5 + 0.5, 0.0, 1.0);
	// la parete di fronte a chi guarda (in basso) copre di più di quella dietro
	float front = 0.75 + 0.35 * smoothstep(-0.5, 0.9, p.y);
	float a = (wall * smoothstep(0.28, 0.75, streak) * 1.35 + wall * 0.28 + core) * front;
	vec3 c = mix(dark, lit, clamp(light * 0.75 + (streak - 0.45) * 1.1, 0.0, 1.0));
	COLOR = vec4(c, clamp(a, 0.0, 1.0) * v_info.z) * v_tint;
}

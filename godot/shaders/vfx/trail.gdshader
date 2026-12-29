shader_type canvas_item;
// Nastro di fumo dietro ai razzi: bordi morbidi, sbuffi irregolari, testa ancora calda.
// UV.x: 0 in fondo alla scia, 1 dove nasce. UV.y: da un bordo all'altro.
uniform vec4 heat : source_color = vec4(1.0, 0.55, 0.18, 1.0);
uniform float hot_part = 0.16;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float v = UV.y * 2.0 - 1.0;
	float age = 1.0 - UV.x;
	float n = noise(vec2(UV.x * 16.0, UV.y * 2.0)) * 0.65 + noise(vec2(UV.x * 37.0, UV.y * 5.0)) * 0.35;
	float edge = 1.0 - abs(v) - (n - 0.35) * (0.3 + age * 0.7);
	float a = smoothstep(0.0, 0.55, edge) * COLOR.a;
	float hot = (1.0 - smoothstep(0.0, hot_part, age)) * (1.0 - smoothstep(0.15, 0.75, abs(v)));
	float light = 0.86 - 0.22 * v + (n - 0.5) * 0.3;
	COLOR = vec4(mix(COLOR.rgb * light, heat.rgb * 1.25, hot), max(a, hot));
}

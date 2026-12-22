shader_type canvas_item;
// Fondale di prova per il laboratorio VFX (gli scenari veri sono di un altro modulo).
uniform float scroll = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(UV.x * 0.5625, UV.y - scroll) * 9.0;
	float swell = noise(p * 0.7 + TIME * 0.05) * 0.6 + noise(p * 1.9 - TIME * 0.08) * 0.4;
	float ripple = noise(p * vec2(11.0, 19.0) + swell * 5.0 + TIME * 0.5) * 0.6 + noise(p * vec2(23.0, 37.0) - TIME * 0.7) * 0.4;
	float land = smoothstep(0.60, 0.66, noise(p * 0.32 + 4.0) + 0.10 * noise(p * 2.0));
	float shoal = smoothstep(0.50, 0.63, noise(p * 0.32 + 4.0) + 0.10 * noise(p * 2.0));
	vec3 sea = mix(vec3(0.045, 0.20, 0.33), vec3(0.085, 0.32, 0.46), swell);
	sea = mix(sea, vec3(0.22, 0.60, 0.62), shoal * 0.8);
	sea += vec3(0.55, 0.70, 0.75) * smoothstep(0.52, 0.80, ripple * (0.55 + 0.6 * swell)) * 0.45;
	vec3 ground = mix(vec3(0.76, 0.70, 0.54), mix(vec3(0.17, 0.29, 0.15), vec3(0.30, 0.42, 0.21), noise(p * 5.0) * 0.5 + noise(p * 17.0) * 0.3 + noise(p * 41.0) * 0.2), smoothstep(0.66, 0.70, noise(p * 0.32 + 4.0) + 0.10 * noise(p * 2.0)));
	COLOR = vec4(mix(sea, ground, land), 1.0);
}

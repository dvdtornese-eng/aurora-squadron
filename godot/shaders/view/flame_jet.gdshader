shader_type canvas_item;
// La lingua del DRAGON FLAME: dal muso (UV.y 1) alla punta (UV.y 0), larga come il tratto che ferisce. Il rumore che sale la fa lambire;
// il volume di fumo e vampe attorno sono i flipbook dell'emettitore «dragon_flame». Alfa premoltiplicato.
render_mode unshaded, blend_premul_alpha;

uniform float time = 0.0;
uniform float power = 1.0;
uniform float near_half = 0.156;    // mezze larghezze al muso e in punta, come parte di mezzo rettangolo
uniform float far_half = 0.844;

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

vec3 fire(float h) {
	vec3 c = mix(vec3(0.35, 0.02, 0.0), vec3(0.93, 0.18, 0.02), smoothstep(0.05, 0.30, h));
	c = mix(c, vec3(1.0, 0.56, 0.06), smoothstep(0.28, 0.55, h));
	c = mix(c, vec3(1.0, 0.88, 0.32), smoothstep(0.52, 0.80, h));
	return mix(c, vec3(1.0, 0.99, 0.90), smoothstep(0.80, 1.05, h));
}

void fragment() {
	float t = 1.0 - UV.y;                                        // 0 al muso, 1 in punta
	float x = (UV.x - 0.5) * 2.0;
	vec2 p = vec2(x * 3.2, t * 4.2 - time * 9.5);
	float n1 = noise(p);
	float n2 = noise(p * 2.3 + vec2(3.7, -time * 4.0));
	float warp = (n1 - 0.5) * 0.34 * smoothstep(0.0, 0.5, t) + (n2 - 0.5) * 0.16;
	float half_w = mix(near_half, far_half, t);
	float r = abs(x + warp) / max(half_w, 0.02);
	float body = 1.0 - r * r;
	float length_fade = 1.0 - smoothstep(0.55, 1.0, t + (n2 - 0.5) * 0.4);
	float heat = body * (1.08 - t * 0.72) + (n1 - 0.5) * 0.55 + (n2 - 0.5) * 0.35;
	float a = smoothstep(0.02, 0.34, heat) * length_fade * smoothstep(0.0, 0.035, t) * power;
	vec3 c = fire(clamp(heat, 0.0, 1.1));
	// Il cuore al muso è quasi bianco, con un filo d'azzurro come in una fiamma a pressione.
	float jet = (1.0 - smoothstep(0.0, 0.26, t)) * max(0.0, 1.0 - r * 2.2);
	c = mix(c, vec3(0.82, 0.92, 1.0), jet * 0.8);
	COLOR = vec4(c * a * 1.08, a * 0.88);
}

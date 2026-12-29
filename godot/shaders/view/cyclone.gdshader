shader_type canvas_item;
// Una tromba d'aria della mossa `cyclone`, vista un po' dall'alto: anelli di nebbia uno sopra l'altro, stretti in basso e larghi in cima.
// Si guardano da davanti a dietro, così la bocca ha il buio dentro e il fianco verso il sole è chiaro.
render_mode unshaded;

uniform vec3 color : source_color = vec3(0.86, 0.90, 0.95);
uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.18);
uniform float time = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;

const int RINGS = 11;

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
	vec2 p = (UV - vec2(0.5, 0.0)) * vec2(2.0, 1.0);
	vec3 c = vec3(0.0);
	float left = 1.0;                     // quanta luce passa ancora
	for (int i = 0; i < RINGS; i++) {
		float h = 1.0 - float(i) / float(RINGS - 1);       // 1 la bocca, 0 la punta
		float wide = 0.11 + 0.60 * pow(h, 1.35);
		vec2 centre = vec2(0.10 * sin(time * 2.3 + h * 4.0 + seed) * (0.3 + h), mix(0.90, 0.30, h));
		vec2 rel = (p - centre) / vec2(wide, wide * 0.30 + 0.02);
		float d = length(rel);
		if (d > 1.25) {
			continue;
		}
		float angle = atan(rel.y, rel.x);
		float spin = angle + time * (9.0 - 4.5 * h) + h * 6.5 + seed;
		// Due nastri che salgono avvolgendosi, e il grano della nebbia.
		float band = 0.5 + 0.5 * sin(spin * 2.0);
		float grain = noise(vec2(cos(spin), sin(spin)) * 2.6 + vec2(h * 7.0, seed));
		float rim = smoothstep(0.52, 0.90, d) * (1.0 - smoothstep(0.96, 1.22, d + (grain - 0.5) * 0.25));
		float front = smoothstep(-0.7, 0.7, rel.y);        // il lato verso chi guarda
		float light = 0.26 + 0.46 * clamp(-rel.x * 0.6 + rel.y * 0.15 + 0.4, 0.0, 1.0) + 0.42 * band * grain;
		float a = rim * (0.26 + 0.50 * band * (0.4 + 0.9 * grain)) * mix(0.55, 1.0, front);
		vec3 k = mix(color * light * 1.15, tint, 0.28 * band * h);
		k += vec3(1.0) * pow(band, 5.0) * rim * 0.20 * front;
		// Dentro la bocca è buio.
		float hole = (1.0 - smoothstep(0.35, 0.85, d)) * step(0.95, h) * 0.55;
		k = mix(k, vec3(0.10, 0.12, 0.17), hole / max(a + hole, 0.001));
		a = clamp(a + hole, 0.0, 0.92);
		c += left * a * k;
		left *= 1.0 - a;
	}
	// La polvere d'acqua che si alza dove tocca.
	vec2 foot = (p - vec2(0.0, 0.92)) / vec2(0.42, 0.10);
	float dust = (1.0 - smoothstep(0.2, 1.0, length(foot))) * (0.35 + 0.65 * noise(foot * 2.4 + vec2(time * 3.0, seed)));
	c += left * dust * 0.7 * color;
	left *= 1.0 - dust * 0.7;
	float a = 1.0 - left;
	COLOR = vec4(c / max(a, 0.001), a * power);
}

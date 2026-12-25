shader_type canvas_item;
// Un'onda della mossa `tide` che sale per tutta la larghezza: davanti la cresta che si rovescia, dietro la schiena d'acqua, poi la scia di
// schiuma. In alto nel rettangolo c'è la cresta. La luce viene da in alto a sinistra, come per tutto il resto.
render_mode unshaded;

uniform vec3 deep : source_color = vec3(0.02, 0.22, 0.34);
uniform vec3 shallow : source_color = vec3(0.10, 0.66, 0.70);
uniform vec2 size = vec2(440.0, 190.0);      // unità del campo
uniform float time = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;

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

float crest(float x) {
	return 26.0 + 9.0 * sin(x * 0.021 + seed + time * 1.3) + 6.0 * sin(x * 0.053 - time * 2.1 + seed * 2.0) + 7.0 * (noise(vec2(x * 0.10, time * 2.4 + seed)) - 0.5);
}

void fragment() {
	vec2 at = UV * size;
	float edge = crest(at.x);
	float d = at.y - edge;                           // 0 sul filo della cresta, cresce verso la schiena
	float slope = crest(at.x + 3.0) - edge;
	float fine = noise(at * vec2(0.16, 0.34) + vec2(seed, -time * 5.0));
	float broad = noise(at * vec2(0.045, 0.10) + vec2(seed, -time * 2.2));
	// Il labbro arrotolato (0-22), la schiena che scende (22-110), la scia (oltre).
	float lip = 1.0 - smoothstep(10.0, 24.0, d + fine * 9.0);
	float body = 1.0 - smoothstep(66.0, 122.0, d + broad * 26.0);
	float round_ = sin(clamp(d / 100.0, 0.0, 1.0) * 3.14159);
	float light = clamp(0.35 + 0.55 * round_ - slope * 0.06 + (broad - 0.5) * 0.35, 0.0, 1.0);
	vec3 c = mix(deep, shallow, light);
	c += vec3(0.55, 0.95, 0.95) * pow(clamp(light * (0.65 + 0.5 * fine), 0.0, 1.0), 6.0) * 0.55;       // riflessi
	// Sotto il labbro c'è l'ombra che lo stacca dalla schiena.
	c *= 1.0 - 0.45 * smoothstep(12.0, 22.0, d) * (1.0 - smoothstep(24.0, 46.0, d));
	// Venature di schiuma tirate lungo la schiena.
	float vein = smoothstep(0.60, 0.78, noise(vec2(at.x * 0.10 + broad * 3.0, d * 0.045 - time * 1.4 + seed)));
	c = mix(c, vec3(0.86, 0.97, 0.98), vein * 0.55 * body);
	vec3 foam = mix(vec3(0.70, 0.88, 0.92), vec3(1.0), smoothstep(0.25, 0.75, fine + 0.25 - d * 0.02));
	c = mix(c, foam, lip);
	float a = smoothstep(-2.0, 1.5, d) * max(body * 0.94, lip);
	// La scia che resta, a chiazze.
	float wake = (1.0 - smoothstep(110.0, size.y - 14.0, d)) * smoothstep(80.0, 116.0, d) * smoothstep(0.48, 0.70, fine * 0.6 + broad * 0.5);
	c = mix(c, vec3(0.90, 0.98, 1.0), wake);
	a = max(a, wake * 0.6);
	// Spruzzi davanti alla cresta.
	float drop = step(0.90, noise(at * 0.42 + vec2(seed * 3.0, time * 9.0))) * smoothstep(-22.0, -2.0, d) * step(d, 0.0);
	c = mix(c, vec3(1.0), drop);
	a = max(a, drop * 0.85);
	COLOR = vec4(c, a * power);
}

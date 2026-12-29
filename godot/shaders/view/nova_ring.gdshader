shader_type canvas_item;
// L'onda della mossa `nova`: una ciambella d'aria compressa che si allarga, illuminata dal sole in alto a sinistra, così ha spessore.
// Il rettangolo è centrato sull'aereo e grande quanto l'onda. Alfa premoltiplicato.
render_mode unshaded, blend_premul_alpha;

uniform vec3 color : source_color = vec3(0.55, 0.85, 1.0);
uniform float radius = 100.0;       // unità del campo
uniform float side = 240.0;         // lato del rettangolo
uniform float thickness = 24.0;
uniform float power = 1.0;
uniform float time = 0.0;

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
	vec2 rel = (UV - 0.5) * side;
	float dist = length(rel);
	vec2 dir = rel / max(dist, 0.001);
	float n = noise(dir * 9.0 + vec2(0.0, dist * 0.05 - time * 3.0));
	float x = (dist - radius + (n - 0.5) * thickness * 0.5) / thickness;       // 0 sul filo dell'onda
	// Sezione rotonda della ciambella: il fianco verso il sole è chiaro, l'altro in ombra.
	float body = 1.0 - smoothstep(0.55, 1.0, abs(x));
	float z = sqrt(max(0.0, 1.0 - clamp(x * x, 0.0, 1.0)));
	vec3 normal = normalize(vec3(dir * clamp(x, -1.0, 1.0), z + 0.05));
	float light = max(dot(normal, vec3(-0.48, -0.58, 0.66)), 0.0);
	float crest = exp(-pow((x - 0.30) * 4.5, 2.0));
	vec3 c = color * (0.35 + 0.75 * light) + vec3(1.0) * (crest * 0.9 + pow(light, 8.0) * 0.6);
	float a = body * (0.35 + 0.40 * smoothstep(-0.8, 0.6, x)) + crest * 0.45;
	// Dentro resta un'aria chiara che si spegne verso il centro.
	float wake = smoothstep(radius * 0.45, max(radius - thickness * 0.4, 1.0), dist) * step(dist, radius) * (0.6 + 0.4 * n);
	c = c * a + color * wake * 0.30;
	a = clamp(a + wake * 0.10, 0.0, 0.95);
	COLOR = vec4(c * power, a * power);
}

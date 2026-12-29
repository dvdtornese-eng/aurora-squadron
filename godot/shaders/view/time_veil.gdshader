shader_type canvas_item;
// La mossa `chrono` (e il freddo di `ice`): il mondo si raffredda, ai bordi cresce la brina e dall'aereo si allargano anelli lentissimi, con le tacche di un
// orologio fermo. Nessuna lettura dello schermo: è un velo, costa poco anche sul telefono.
render_mode unshaded;

uniform vec2 size = vec2(420.0, 680.0);     // unità del campo
uniform vec2 centre = vec2(210.0, 500.0);
uniform float time = 0.0;
uniform float power = 0.0;
uniform float motion = 1.0;                 // 0 con il movimento ridotto
uniform float dial = 1.0;                   // 0 per la mossa `ice`: solo freddo e brina, niente anelli né tacche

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
	vec2 at = UV * size;
	vec2 rel = at - centre;
	float dist = length(rel);
	vec3 c = vec3(0.06, 0.19, 0.42);
	float a = 0.36;
	vec2 side = min(at - vec2(30.0, 0.0), size - vec2(30.0, 0.0) - at);
	float edge = max(min(side.x, side.y), 0.0);
	float frost = 1.0 - smoothstep(4.0, 74.0, edge + noise(at * 0.09) * 36.0 - noise(at * 0.31) * 14.0);
	c = mix(c, vec3(0.80, 0.93, 1.0), frost);
	a = mix(a, 0.72, frost);
	// Anelli che avanzano appena: il tempo quasi fermo si legge da lì.
	float phase = fract((dist - time * 9.0 * motion) / 74.0);
	float ring = exp(-pow((phase - 0.5) * 30.0, 2.0)) * (1.0 - smoothstep(60.0, 380.0, dist));
	float angle = atan(rel.y, rel.x);
	// Le tacche di un quadrante attorno all'aereo: sessanta, una ogni cinque più lunga.
	float minute = angle / 6.28318 * 60.0;
	float big = step(abs(fract(minute / 5.0 + 0.5) - 0.5), 0.1);
	float tick = step(abs(fract(minute + 0.5) - 0.5), 0.13) * step(mix(50.0, 45.0, big), dist) * step(dist, 55.0);
	float rim = exp(-pow((dist - 58.0) * 0.9, 2.0));
	float light = max(ring * 0.75, max(tick, rim) * 0.9) * dial;
	c = mix(c, vec3(0.66, 0.90, 1.0), light);
	a = mix(a, 0.85, light);
	COLOR = vec4(c, a * power);
}

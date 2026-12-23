shader_type canvas_item;
// Il varco degli eventi a sorpresa: un pozzo a spirale, scuro in fondo, con i bracci che risucchiano verso il centro.
// Si disegna su un quadrato; `open` 0..1 lo allarga dal centro, `clock` lo fa girare (si ferma con il gioco).
render_mode unshaded;

uniform vec3 deep : source_color = vec3(0.03, 0.01, 0.10);
uniform vec3 arm : source_color = vec3(0.52, 0.24, 0.90);
uniform vec3 edge : source_color = vec3(0.34, 0.72, 0.94);
uniform float clock = 0.0;
uniform float open = 1.0;

varying flat float v_fade;

void vertex() {
	v_fade = COLOR.a;      // della texture non si usa niente: solo l'opacità del nodo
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

// filamenti lungo il pozzo: il rumore si legge in (angolo, profondità) e scorre verso il fondo
float threads(float ang, float depth, float turns, float speed) {
	vec2 q = vec2(ang * turns, depth * 2.2 - clock * speed);
	// due letture accostate sul giro, così dove l'angolo ricomincia non resta la riga
	float a = noise(q) * 0.65 + noise(q * vec2(2.0, 2.7)) * 0.35;
	float b = noise(q - vec2(6.28318 * turns, 0.0)) * 0.65 + noise((q - vec2(6.28318 * turns, 0.0)) * vec2(2.0, 2.7)) * 0.35;
	return mix(a, b, smoothstep(0.0, 6.28318, ang) );
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(open, 0.001);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	// un pozzo: la profondità cresce in fretta verso il centro, e il centro si sposta un poco in alto (lo si guarda di sbieco)
	vec2 eye = p + vec2(0.0, 0.16) * (1.0 - r);
	float re = max(length(eye), 0.001);
	float depth = -log(re + 0.04);
	float ang = mod(atan(eye.y, eye.x) + depth * 1.7 + clock * 0.9, 6.28318);
	float far = threads(ang, depth * 1.6, 2.4, 1.3);
	float near = threads(mod(ang + 2.1 + clock * 0.35, 6.28318), depth, 4.0, 2.4);
	float light_far = smoothstep(0.45, 0.85, far);
	float light_near = smoothstep(0.58, 0.86, near);
	vec3 c = mix(deep, arm * 0.75, light_far * smoothstep(0.12, 0.75, re));
	c = mix(c, edge, light_near * smoothstep(0.2, 0.95, re) * 0.85);
	// gli anelli di luce che scendono nel pozzo
	float ring = pow(max(0.0, sin(depth * 9.0 - clock * 3.0 + far * 2.5)), 6.0);
	c += arm * ring * 0.35 * smoothstep(0.15, 0.6, re);
	// il fondo è buio, con un lume lontanissimo
	c *= smoothstep(0.02, 0.55, re);
	c += edge * (1.0 - smoothstep(0.0, 0.1, re)) * 0.55;
	// il labbro: acceso dove il varco strappa lo spazio, in ombra in alto perché sta dentro
	c += mix(arm, edge, near) * smoothstep(0.82, 0.97, r) * (0.35 + 0.65 * light_near);
	c *= 1.0 - 0.5 * smoothstep(0.45, 1.0, r) * (1.0 - smoothstep(-0.8, 0.2, p.y));
	float a = 1.0 - smoothstep(0.9, 1.0, r + 0.07 * (far - 0.5));
	COLOR = vec4(c, a * v_fade);
}

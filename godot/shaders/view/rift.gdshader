shader_type canvas_item;
// Il buco nero della mossa `rift`: una palla nera col filo di luce attorno, il disco che le gira intorno visto di taglio, davanti e dietro, e i
// bracci che cadono verso il centro. Alfa premoltiplicato: il nero copre, la luce si somma.
render_mode unshaded, blend_premul_alpha;

uniform vec3 color : source_color = vec3(0.78, 0.48, 1.0);
uniform float eye = 0.16;            // raggio della palla nera, 1 = mezzo rettangolo
uniform float time = 0.0;
uniform float power = 1.0;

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
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float angle = atan(p.y, p.x);
	vec3 c = vec3(0.0);
	float a = 0.0;
	// Bracci a spirale: più vicino al centro, più girano.
	float swirl = angle + 2.6 * log(max(d, 0.02)) + time * 3.2;
	float grain = noise(vec2(cos(swirl), sin(swirl)) * 3.2 + vec2(d * 5.0 + time * 1.6, 0.0));
	float arm = pow(0.5 + 0.5 * sin(swirl * 3.0), 2.0) * (0.35 + 0.9 * grain);
	float reach = smoothstep(1.0, 0.45, d) * smoothstep(eye * 0.9, eye * 1.5, d);
	c += color * arm * reach * 0.75;
	a += reach * (0.40 + 0.28 * arm);
	// Il buio che si addensa attorno.
	a = max(a, 0.75 * smoothstep(0.62, eye, d));
	// Il disco di taglio, inclinato; metà passa dietro la palla e metà davanti.
	float tilt = -0.32;
	vec2 q = vec2(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt));
	vec2 flat_ = vec2(q.x, q.y / 0.30);
	float r = length(flat_);
	float turn = atan(flat_.y, flat_.x) + time * 7.0 + 1.4 * log(max(r, 0.02));
	float dust = noise(vec2(cos(turn), sin(turn)) * 4.0 + vec2(r * 14.0, 0.0));
	float disc = smoothstep(eye * 1.35, eye * 1.75, r) * (1.0 - smoothstep(eye * 2.6, eye * 3.9, r)) * (0.35 + 0.9 * dust);
	float near = 1.0 - smoothstep(eye * 1.2, eye * 3.4, r);
	vec3 hot = mix(color, vec3(1.0, 0.93, 0.82), near) * (1.15 + 0.55 * clamp(-flat_.x / max(r, 0.001), 0.0, 1.0));
	float ball = 1.0 - smoothstep(eye * 0.94, eye * 1.02, d);
	float behind = disc * step(q.y, 0.0) * (1.0 - ball);
	float front = disc * step(0.0, q.y);
	c = c * (1.0 - behind) + hot * behind;
	a = max(a, behind);
	c *= 1.0 - ball;
	a = max(a, ball);
	// Luce piegata tutto attorno: il filo sottile e l'arco del disco che sta dietro.
	float ring = exp(-pow((d - eye * 1.10) / (eye * 0.075), 2.0)) + 0.45 * exp(-pow((d - eye * 1.42) / (eye * 0.16), 2.0)) * (0.4 + 0.6 * dust);
	c += mix(color, vec3(1.0), 0.72) * ring;
	c = c * (1.0 - front) + hot * front;
	a = clamp(max(a, front) + ring * 0.4, 0.0, 1.0);
	COLOR = vec4(c * power, a * power);
}

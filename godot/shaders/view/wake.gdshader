shader_type canvas_item;
// Scia di una nave: schiuma lungo lo scafo, baffi di prua e acqua bianca dietro la poppa.
// Il rettangolo sta sotto lo scafo, con la prua in alto. Le misure sono in unità del mondo.
render_mode blend_mix, unshaded;

uniform vec2 box = vec2(100.0, 300.0);
uniform vec2 hull = vec2(30.0, 120.0);
uniform float lead = 10.0;      // acqua libera davanti alla prua
uniform float flow = 40.0;      // velocità dell'acqua lungo lo scafo
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec4 foam : source_color = vec4(0.90, 0.97, 0.98, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130) + 0.37);
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * box.x, UV.y * box.y - lead);
	float along = p.y;
	float side = abs(p.x);
	float half_w = hull.x * 0.5;
	// La grana della schiuma cresce con la nave, meno che in proporzione.
	float grain = 1.6 / sqrt(max(half_w, 2.0) / 5.0);
	vec2 w = vec2(p.x, along - mod(TIME * flow, 4096.0)) * grain + seed;
	float n = noise(w * 0.22) * 0.45 + noise(w * 0.52 + 9.1) * 0.33 + noise(w * 1.15 + 3.7) * 0.22;
	// Profilo dello scafo: si stringe verso prua.
	float edge = half_w * smoothstep(-0.02, 0.30, along / hull.y) * (1.0 - 0.25 * smoothstep(0.85, 1.0, along / hull.y));
	float on_hull = step(0.0, along) * (1.0 - smoothstep(hull.y * 0.96, hull.y * 1.02, along));
	float skirt = on_hull * (1.0 - smoothstep(0.0, 1.0 + half_w * 0.22, side - edge)) * 0.72;
	// Baffi: due linee che si aprono dalla prua e svaniscono lontano.
	float arm = half_w * 0.45 + along * 0.24;
	float arm_w = 0.6 + half_w * 0.09 + along * 0.05;
	float fade = exp(-along / (hull.y * 0.75)) * smoothstep(-0.02, 0.06, along / hull.y);
	float off = (side - arm) / arm_w;
	float arms = exp(-off * off) * fade;
	float inner = (1.0 - smoothstep(arm * 0.4, arm, side)) * fade * 0.10;
	// Acqua bianca dietro la poppa.
	float aft = along - hull.y * 0.93;
	float tail = box.y - lead - hull.y;
	float churn_w = half_w * (0.75 + 0.55 * clamp(aft / tail, 0.0, 1.0));
	float churn = smoothstep(0.0, hull.y * 0.05, aft) * (1.0 - smoothstep(0.25, 1.0, aft / tail)) * (1.0 - smoothstep(0.35, 1.0, side / churn_w));
	float body = max(skirt, max(arms * 1.1, churn * 0.86)) + inner;
	float a = smoothstep(0.30, 0.90, body * (0.25 + n * 1.45)) * 0.85;
	COLOR = vec4(foam.rgb, foam.a * a * strength) * vec4(COLOR.rgb, 1.0);
}

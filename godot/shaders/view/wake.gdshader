shader_type canvas_item;
// Scia di una nave vista dall'alto: ombra sul mare, acqua smossa, schiuma lungo lo scafo, baffi di prua (scia di
// Kelvin) e schiuma turbolenta dietro la poppa. Il rettangolo sta sotto lo scafo, con la prua in alto.
// Le misure sono in unità del mondo. Quattro letture di una piccola texture ripetibile: va bene sul telefono.
render_mode blend_mix, unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;   // R nuvole, G grana, B merletto
uniform vec2 box = vec2(100.0, 300.0);
uniform vec2 hull = vec2(30.0, 120.0);
uniform float lead = 10.0;      // acqua libera davanti alla prua
uniform float flow = 40.0;      // velocità dell'acqua lungo lo scafo
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform float wash = 1.0;       // 0 = nave ferma che affonda: restano ombra e poca acqua smossa

const vec2 SUN_SHADOW = vec2(0.66, 0.75);      // verso in cui cade l'ombra, sullo schermo
varying flat vec2 v_shadow;

void vertex() {
	v_shadow = normalize(vec2(dot(MODEL_MATRIX[0].xy, SUN_SHADOW), dot(MODEL_MATRIX[1].xy, SUN_SHADOW)));
}

// Distanza approssimata dal profilo dello scafo (negativa dentro): prua a punta, poppa un poco stretta.
float hull_dist(vec2 p, float half_w, float len) {
	float u = clamp(p.y / len, 0.0, 1.0);
	float bow = 1.0 - clamp(u / 0.32, 0.0, 1.0);
	float stern = clamp((u - 0.78) / 0.22, 0.0, 1.0);
	float w = half_w * (1.0 - bow * bow) * (1.0 - 0.34 * stern * stern);
	vec2 d = vec2(abs(p.x) - w, max(-p.y, p.y - len));
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = vec2((UV.x - 0.5) * box.x, UV.y * box.y - lead);
	float len = hull.y;
	float half_w = hull.x * 0.5;
	float big = sqrt(max(half_w, 4.0) / 5.0);       // la grana cresce con la nave, meno che in proporzione
	float along = p.y;
	float u = along / len;
	float side = abs(p.x);
	float d = hull_dist(p, half_w, len);

	// Coordinate dell'acqua: ogni strato scorre per conto suo, così il disegno non si ripete mai uguale.
	float tile = 46.0 * big;
	vec2 q = p / tile + seed;
	vec4 slow = texture(noise_tex, q * vec2(0.55, 0.42) - vec2(0.0, fract(TIME * flow * 0.42 / (tile * 1.0))));
	vec2 warp = (slow.rg - 0.5) * vec2(0.34, 0.20);
	vec4 lace = texture(noise_tex, q * vec2(1.0, 0.62) + warp - vec2(0.0, fract(TIME * flow * 0.62 / tile)));
	vec4 lace2 = texture(noise_tex, q.yx * vec2(1.31, 1.73) - warp.yx - vec2(fract(TIME * flow * 1.31 / tile), 0.37));
	vec4 fine = texture(noise_tex, q * vec2(2.9, 1.9) - warp - vec2(0.0, fract(TIME * flow * 1.9 / tile)));
	float n_slow = slow.r;
	float foam_tex = lace.b * 0.62 + lace2.b * 0.38;

	// ---- poppa: nasce densa e stretta, si allarga, si sfilaccia in chiazze e si perde ----
	float aft = along - len * 0.93;
	float tail = box.y - lead - len * 0.93;
	float k = clamp(aft / tail, 0.0, 1.0);
	float born = smoothstep(-len * 0.02, len * 0.05, aft);
	float churn_w = half_w * (0.50 + 1.25 * sqrt(k)) + 0.6;
	float ragged = (n_slow - 0.5) * half_w * (0.5 + 2.2 * k) + (fine.g - 0.5) * half_w * 0.35;
	float across = (side + ragged) / churn_w;
	float core = 1.0 - smoothstep(0.35, 1.08, across);
	float left = 1.0 - k;
	float dens = born * core * left * sqrt(left);
	// Due filetti più bianchi usciti dalle eliche, che ondeggiano.
	float prop = (side + (n_slow - 0.5) * half_w * 0.7 - half_w * (0.30 + 0.35 * k)) / (half_w * 0.24 + 0.5);
	dens += born * exp(-prop * prop) * left * left * 0.35;
	dens *= wash;
	float foam_stern = smoothstep(1.02 - dens * 1.08, 1.30 - dens * 0.72, foam_tex * 0.8 + fine.g * 0.28) * min(1.0, dens * 2.4);
	// Appena dietro la poppa è quasi tutta bianca, ma con dentro le venature.
	foam_stern = max(foam_stern, born * core * (1.0 - smoothstep(0.0, 0.20, k)) * (0.20 + 0.80 * smoothstep(0.28, 0.72, fine.g * 0.55 + lace.b * 0.45)) * wash);

	// ---- baffi di prua: la V di Kelvin, con creste corte e sottili ----
	float spread = half_w * smoothstep(-0.02, 0.26, u) * 0.92 + 0.7 + max(along, 0.0) * 0.215;
	float wob = (n_slow - 0.5) * (1.2 + half_w * 0.22);
	float off = side + wob - spread;                 // distanza dal braccio, positiva verso fuori
	float arm_w = 0.55 + half_w * 0.055 + max(along, 0.0) * 0.012;
	float fade = exp(-max(along, 0.0) / (len * 0.72)) * smoothstep(-0.015, 0.04, u);
	float line = off / arm_w;
	float crest_main = exp(-line * line) * fade;
	// Le creste secondarie si staccano in obliquo dal braccio, verso dentro.
	float wave = 3.6 + half_w * 0.34;
	float phase = fract((along - side * 1.75 + (slow.g - 0.5) * wave * 0.9 + n_slow * wave * 0.45) / wave);
	float ridge = 1.0 - smoothstep(0.0, 0.30, abs(phase - 0.5));
	float band = smoothstep(-arm_w * 9.0, -arm_w * 0.5, off) * (1.0 - smoothstep(0.0, arm_w * 1.8, off));
	float crests = ridge * band * fade * smoothstep(0.22, 0.56, lace2.r);
	float arms = (crest_main * smoothstep(0.30, 0.72, foam_tex * 0.55 + fine.g * 0.55) * 1.15 + crests * 0.95 * smoothstep(0.12, 0.62, fine.g)) * wash;

	// ---- bordo d'acqua lungo lo scafo ----
	float skirt_w = 1.0 + half_w * 0.15 + (lace.r - 0.5) * half_w * 0.16;
	float skirt = (1.0 - smoothstep(0.0, max(skirt_w, 0.6), d)) * step(-0.02, u) * (1.0 - smoothstep(0.98, 1.04, u));
	float bow_push = 1.0 - smoothstep(0.0, 0.45, u);
	float foam_side = skirt * smoothstep(0.62 - bow_push * 0.32, 0.95 - bow_push * 0.25, foam_tex * 0.55 + fine.g * 0.5) * (0.35 + 0.65 * wash);

	// ---- acqua aerata, turchese, sotto e attorno alla schiuma ----
	float aer_w = churn_w * 1.35 + 1.5;
	float aerated = born * (1.0 - smoothstep(0.25, 1.15, (side + ragged * 0.8) / aer_w)) * left * wash;
	aerated = max(aerated, (1.0 - smoothstep(0.0, 2.0 + half_w * 0.45, d)) * step(0.0, u) * 0.55);
	aerated = max(aerated, exp(-line * line * 0.16) * fade * 0.55 * wash);
	aerated *= 0.55 + 0.75 * slow.r;

	// ---- ombra e occlusione: la nave appoggia sul mare ----
	float reach = 1.6 + half_w * 0.24;
	float sd = hull_dist(p - v_shadow * reach, half_w * 0.98, len);
	float shade = (1.0 - smoothstep(-reach * 0.4, reach * 0.9, sd)) * 0.50;
	shade = max(shade, (1.0 - smoothstep(-1.0, 1.0 + half_w * 0.10, d)) * 0.34);

	// Di notte la schiuma non deve brillare più della nave.
	float day = smoothstep(0.80, 0.97, dot(tint.rgb, vec3(0.299, 0.587, 0.114)));
	float night_dim = mix(0.68, 1.0, day);
	float foam = clamp(max(max(foam_stern * 0.96, arms), foam_side), 0.0, 1.0);
	// Niente tagli: tutto muore prima dei bordi del rettangolo.
	float border = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.90, 1.0, UV.x)) * (1.0 - smoothstep(0.72, 1.0, UV.y)) * smoothstep(0.0, 0.01, UV.y);

	vec3 water = mix(vec3(0.20, 0.52, 0.56), vec3(0.45, 0.72, 0.72), clamp(dens, 0.0, 1.0));
	vec3 white = mix(vec3(0.66, 0.80, 0.83), vec3(0.95, 0.98, 0.98), smoothstep(0.20, 0.92, foam * (0.22 + fine.g * 0.55 + lace2.b * 0.55)));
	// Strati uno sull'altro: ombra, acqua aerata, schiuma.
	float a1 = clamp(aerated * 0.50, 0.0, 0.55);
	float a2 = foam * mix(0.70, 0.93, clamp(dens * 1.5, 0.0, 1.0)) * night_dim;
	float a0 = shade * (1.0 - foam_stern * 0.7);
	vec3 col = vec3(0.005, 0.035, 0.06) * a0;
	float a = a0;
	col = water * tint.rgb * mix(0.6, 1.0, day) * a1 + col * (1.0 - a1);
	a = a1 + a * (1.0 - a1);
	col = white * tint.rgb * night_dim * a2 + col * (1.0 - a2);
	a = a2 + a * (1.0 - a2);
	COLOR = vec4(col / max(a, 0.001), a * border * strength * tint.a);
}

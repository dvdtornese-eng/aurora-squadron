// La vernice dell'officina. `paint_map` ha la stessa forma del foglio dello sprite (strumenti/sprite/mappe.py):
// R, G = punto del modello (x verso destra, y verso il muso), B = vernice di base, A = vernice di rifinitura.
// Si cambia la tinta della materia e si tiene la sua luce: ombre, lamiere e riflessi del rendering restano.
uniform sampler2D paint_map : filter_linear, repeat_disable, hint_default_transparent;
uniform vec4 body_color;              // a = 0: colore di fabbrica
uniform vec4 trim_color;              // a = 0: colore di fabbrica
uniform vec4 pattern_color;
uniform int pattern = 0;              // ordine di Garage.PATTERNS
uniform int finish = 0;               // ordine di Garage.FINISHES
uniform vec4 span = vec4(0.0, 1.0, 0.0, 1.0);   // x0, x1, coda, muso nelle coordinate della mappa
uniform vec2 ref_lum = vec2(0.4, 0.5);          // luminanza media di base e rifinitura nello sprite di fabbrica

const vec3 LUMA = vec3(0.3, 0.59, 0.11);

float paint_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
			dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// Il colore `t` con la luce che aveva la vernice di prima (l), rispetto alla sua media (ref).
vec3 tinted(vec3 t, float l, float ref) {
	float k = l / max(ref, 0.05);
	float high = clamp((l - ref) / max(1.0 - ref, 0.05), 0.0, 1.0);
	// I colori molto chiari e molto scuri tengono un po' di rilievo invece di appiattirsi.
	vec3 base = k <= 1.0 ? t * mix(1.0, k, 0.92) : mix(min(t * (1.0 + (k - 1.0) * 0.25), vec3(1.0)), vec3(1.0), high * 0.75);
	return base;
}

float edge(float a, float b, float x) {
	return smoothstep(a - 0.005, a + 0.005, x) * (1.0 - smoothstep(b - 0.005, b + 0.005, x));
}

// Quanto il disegno copre il punto: u da -0.5 a 0.5 lungo l'apertura, v da 0 (coda) a 1 (muso).
float decal(float u, float v) {
	float a = abs(u);
	if (pattern == 1) return edge(0.012, 0.036, a);
	if (pattern == 2) return edge(0.385, 0.6, a);
	if (pattern == 3) return edge(0.19, 0.33, a) * step(0.5, fract((a - 0.19) / 0.056));
	if (pattern == 4) return edge(0.84, 1.2, v);
	if (pattern == 5) return edge(-0.2, 0.22, v + a * 0.35);
	if (pattern == 6) return step(u, 0.0);
	if (pattern == 7) return edge(0.74, 1.2, v) * mod(floor(u * 28.0) + floor(v * 22.0), 2.0);
	if (pattern == 8) return edge(0.30, 0.52, fract(v * 4.6 + a * 4.2)) * edge(0.07, 0.6, a);
	if (pattern == 9) return smoothstep(0.55, 0.72, sin(v * 38.0 + sin(u * 26.0) * 2.4 + a * 14.0)) * smoothstep(0.02, 0.06, a);
	if (pattern == 10) {
		float n = paint_noise(vec2(u + v * 0.6, v - u * 0.8) * vec2(9.0, 4.0));
		return step(0.56, n);
	}
	if (pattern == 11) {
		float tongue = 0.16 + 0.20 * pow(abs(sin(u * 46.0 + 0.6)), 3.0) + 0.09 * abs(sin(u * 19.0 + 2.0));
		return smoothstep(-0.008, 0.008, v - (1.0 - tongue));
	}
	return 0.0;
}

// Il punto del modello è scritto a 8 bit: su un bordo netto si vedrebbero i gradini. La media di quattro letture li toglie.
vec2 model_point(vec2 uv) {
	vec2 t = 1.0 / vec2(textureSize(paint_map, 0));
	return (texture(paint_map, uv + t * vec2(-1.0, -0.4)).rg + texture(paint_map, uv + t * vec2(0.4, -1.0)).rg
			+ texture(paint_map, uv + t * vec2(1.0, 0.4)).rg + texture(paint_map, uv + t * vec2(-0.4, 1.0)).rg) * 0.25;
}

vec3 repaint(vec3 c, vec2 uv) {
	vec4 m = texture(paint_map, uv);
	float body = m.b;
	float trim = m.a;
	float cover = clamp(body + trim, 0.0, 1.0);
	if (cover < 0.01) {
		return c;
	}
	float l = dot(c, LUMA);
	float ref = mix(ref_lum.x, ref_lum.y, trim / max(cover, 0.01));
	vec2 at = pattern > 0 || finish > 0 ? model_point(uv) : m.rg;
	float u = (at.x - (span.x + span.y) * 0.5) / max(span.y - span.x, 0.05);
	float v = (at.y - span.z) / max(span.w - span.z, 0.05);
	vec3 out_c = c;
	out_c = mix(out_c, tinted(body_color.rgb, l, ref_lum.x), body * body_color.a);
	out_c = mix(out_c, tinted(trim_color.rgb, l, ref_lum.y), trim * trim_color.a);
	if (pattern > 0) {
		float d = decal(u, v);
		vec3 ink = pattern_color.rgb;
		if (pattern == 11) {
			// La fiamma: chiara in punta al muso, del colore scelto dove finisce.
			ink = mix(pattern_color.rgb, vec3(1.0, 0.86, 0.25), smoothstep(0.78, 0.98, v));
		}
		out_c = mix(out_c, tinted(ink, l, ref), d * cover);
	}
	if (finish > 0) {
		float now = dot(out_c, LUMA);
		vec3 f = out_c;
		if (finish == 1) {         // opaca: luci e ombre schiacciate, colore più spento
			f = mix(vec3(now), out_c, 0.85);
			f = mix(f, f * (ref / max(l, 0.05)), 0.35) * 0.94;
		} else if (finish == 2) {  // vissuta: vernice sbiadita a chiazze, sporco, metallo nudo
			float n = paint_noise(vec2(u, v) * vec2(26.0, 20.0));
			float wide = paint_noise(vec2(u, v) * vec2(7.0, 5.0) + 3.0);
			f = mix(f, vec3(now) * vec3(1.02, 0.97, 0.9), 0.3) * (0.78 + 0.34 * wide);
			f = mix(f, vec3(0.62, 0.62, 0.6) * (l / max(ref, 0.05)), step(0.76, n) * step(0.45, wide));
		} else if (finish == 3) {  // lucida: più contrasto e un riflesso netto
			f = out_c * clamp(1.0 + (l / max(ref, 0.05) - 1.0) * 0.45, 0.6, 1.35);
			f += vec3(smoothstep(ref * 1.12, ref * 1.55 + 0.05, l) * 0.35);
		} else {                   // cromata: specchia cielo e mare, con bagliori
			float k = l / max(ref, 0.05);
			float band = 0.5 + 0.5 * sin(u * 17.0 + v * 9.0 + k * 3.0);
			vec3 sky = mix(vec3(0.28, 0.34, 0.45), vec3(0.93, 0.97, 1.0), band);
			f = mix(out_c, vec3(0.75), 0.55) * sky * clamp(0.25 + k * 0.95, 0.0, 1.7);
			f += vec3(smoothstep(1.15, 1.7, k) * 0.5);
		}
		out_c = mix(out_c, clamp(f, 0.0, 1.0), cover);
	}
	return out_c;
}

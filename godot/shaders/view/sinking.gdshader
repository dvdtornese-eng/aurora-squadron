shader_type canvas_item;
// Un troncone di nave che affonda: taglio a dente di sega sulla stessa immagine dello scafo, acqua che sale,
// schiuma sulla linea di galleggiamento, parte sommersa tinta di mare, sfocata, che poi sparisce.
// Le misure sono in unità del mondo, nel sistema della nave (prua verso -y).

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 basis;          // da VERTEX al sistema della nave: colonne x (xy) e y (zw)
uniform vec2 origin;
uniform float cut = 0.0;     // altezza della frattura
uniform float cut_amp = 3.0;
uniform float side = 0.0;    // -1 tiene il troncone di prua, +1 quello di poppa, 0 intero (torrette)
uniform float end_from = 0.0;   // y dell'estremità che va sotto per prima
uniform float end_to = 100.0;   // y dell'estremità che va sotto per ultima
uniform float half_w = 20.0;
uniform float list_side = 1.0;  // da che fianco sbanda
uniform float water = -0.3;     // quanto è salita l'acqua: 0 tocca la prima estremità, 1 tutto sotto
uniform float fade = 1.0;
uniform float char_amount = 0.0;    // ancora integro -> annerito
uniform float seed = 0.0;

varying vec2 v_ship;
varying flat vec4 v_tint;

void vertex() {
	v_ship = origin + mat2(basis.xy, basis.zw) * VERTEX;
	v_tint = COLOR;
}

void fragment() {
	vec2 p = v_ship;
	float jag = texture(noise_tex, vec2(p.x / 34.0 + seed, seed * 1.7)).g - 0.5;
	float tooth = abs(fract(p.x / (cut_amp * 1.9) + seed) - 0.5) * 2.0 - 0.5;
	float from_cut = p.y - (cut + jag * cut_amp * 3.2 + tooth * cut_amp * 0.9);
	float keep = side == 0.0 ? 1.0 : step(0.0, from_cut * side);

	vec2 wav = texture(noise_tex, p / 70.0 + vec2(seed, -TIME * 0.11)).rg - 0.5;
	float lace = texture(noise_tex, p / 26.0 + wav * 0.25 + vec2(TIME * 0.05, seed)).b;

	// Quanto il punto è sotto il pelo dell'acqua, in unità del mondo (positivo = sommerso).
	float len = max(abs(end_to - end_from), 1.0);
	float u = (p.y - end_from) / (end_to - end_from);
	u -= list_side * p.x / max(half_w, 1.0) * 0.14;
	float depth = (water - u) * len + (wav.r + wav.g * 0.5) * (5.0 + half_w * 0.22);

	float sunk = clamp(depth / (10.0 + len * 0.20), 0.0, 1.0);
	vec4 c = texture(TEXTURE, UV);
	// Alone attorno alla sagoma: serve alla schiuma sul bordo dell'acqua e alla sfocatura di ciò che è sotto.
	vec2 r = TEXTURE_PIXEL_SIZE * (4.0 + sunk * 10.0);
	vec4 around = texture(TEXTURE, UV + vec2(r.x, r.y)) + texture(TEXTURE, UV - vec2(r.x, r.y))
			+ texture(TEXTURE, UV + vec2(r.x, -r.y)) + texture(TEXTURE, UV - vec2(r.x, -r.y));
	around *= 0.25;
	float wet = step(0.0, depth);
	vec4 soft = (c + around * 2.0) / 3.0;
	c = mix(c, soft, wet * min(1.0, sunk * 2.5));

	// Fuliggine e lamiere annerite; alla frattura restano braci che si spengono.
	float soot = smoothstep(0.35, 0.75, texture(noise_tex, p / 55.0 + seed * 3.1).r);
	c.rgb *= mix(vec3(1.0), mix(vec3(0.80, 0.76, 0.73), vec3(0.30, 0.26, 0.24), soot), char_amount);
	// Di notte un poco di luce di luna, soprattutto sui bordi: il relitto si deve leggere sul mare scuro.
	float day = smoothstep(0.80, 0.97, dot(v_tint.rgb, vec3(0.299, 0.587, 0.114)));
	c.rgb = c.rgb * (1.0 + 0.45 * (1.0 - day)) + vec3(0.62, 0.80, 1.0) * (1.0 - day) * (0.04 + 0.26 * clamp(1.0 - around.a, 0.0, 1.0));
	if (side != 0.0) {
		float torn = 1.0 - smoothstep(0.0, cut_amp * 1.8, abs(from_cut));
		c.rgb = mix(c.rgb, vec3(0.05, 0.04, 0.035), torn * 0.85);
		float ember = (1.0 - smoothstep(0.0, cut_amp * 1.1, abs(from_cut))) * smoothstep(0.45, 0.8, lace);
		c.rgb += vec3(1.3, 0.45, 0.08) * ember * (1.0 - wet) * (1.0 - clamp(water, 0.0, 1.0)) * (0.7 + 0.3 * sin(TIME * 11.0 + p.x));
	}

	// Sott'acqua: tinta del mare, più scura, poi scompare.
	vec3 sea = mix(vec3(0.10, 0.34, 0.40), vec3(0.015, 0.09, 0.15), sunk);
	c.rgb = mix(c.rgb, sea, wet * (0.55 + 0.40 * sunk));
	c.a *= 1.0 - wet * (0.22 + 0.78 * smoothstep(0.15, 1.0, sunk));
	c.a *= keep;

	// Schiuma sulla linea di galleggiamento.
	float band = 1.0 - smoothstep(0.0, 2.2 + half_w * 0.10 + (depth < 0.0 ? 0.0 : 3.0), abs(depth));
	float near_hull = smoothstep(0.02, 0.45, max(c.a, around.a * keep));
	float foam = band * near_hull * smoothstep(0.12, 0.60, lace + band * 0.25);
	// Anche l'acqua che ribolle sulla frattura appena sommersa.
	if (side != 0.0) {
		float boil = (1.0 - smoothstep(0.0, cut_amp * 3.0, abs(from_cut))) * step(-4.0, depth) * (1.0 - sunk);
		foam = max(foam, boil * near_hull * smoothstep(0.35, 0.75, lace));
	}
	foam *= mix(0.68, 1.0, day);
	c.rgb = mix(c.rgb, vec3(0.90, 0.96, 0.97), foam);
	c.a = max(c.a, foam * 0.92);
	c.a *= fade;
	COLOR = c * v_tint;
}

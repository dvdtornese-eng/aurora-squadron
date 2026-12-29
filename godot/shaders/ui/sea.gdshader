shader_type canvas_item;
// Il mare degli sfondi dipinti: i riflessi dorati tremano e l'acqua ondeggia. Solo dentro la fascia indicata, così le navi restano ferme.

uniform vec4 band = vec4(0.5, 0.2, 0.4, 1.0); // centro x, mezza larghezza, orizzonte, fondo (tutto da 0 a 1)

uniform float motion = 1.0;                       // 0 con «Reduce motion»: resta solo il contrasto

const float ROWS = 230.0;

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Una riga d'acqua: ognuna va per conto suo, così non si formano disegni regolari.
float line(float n, float x) {
	return sin(x * (60.0 + 80.0 * chance(n + 3.0)) + chance(n) * 6.283 + TIME * (1.2 + 2.6 * chance(n + 7.0)));
}

void fragment() {
	float depth = clamp((UV.y - band.z) / max(1.0 - band.z, 0.01), 0.0, 1.0);
	float in_x = 1.0 - smoothstep(band.y * 0.6, band.y, abs(UV.x - band.x));
	float in_y = smoothstep(band.z, band.z + 0.02, UV.y) * (1.0 - smoothstep(band.w - 0.03, band.w, UV.y));
	float mask = in_x * in_y;
	float y = UV.y * ROWS;
	float n = floor(y);
	float wave = motion * mix(line(n, UV.x), line(n + 1.0, UV.x), smoothstep(0.0, 1.0, fract(y)));
	vec4 c = texture(TEXTURE, UV + vec2(wave * mix(0.0006, 0.0022, depth), 0.0006 * motion * sin(UV.x * 40.0 + UV.y * 90.0 + TIME * 1.4)) * mask);
	float gold = smoothstep(0.08, 0.36, c.r - c.b) * mask;
	c.rgb *= 1.0 + gold * (0.45 * wave + 0.05 * motion * sin(TIME * 7.3));
	// COLOR contiene già il quadro: moltiplicato per sé stesso prende il contrasto da crepuscolo (lo rifà anche tools/avvio_web.gd).
	COLOR = c * COLOR;
}

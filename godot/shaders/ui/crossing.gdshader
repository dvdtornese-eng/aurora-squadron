shader_type canvas_item;
render_mode unshaded;
// Lo sfondo delle scene (`Crossing`): si vola di fianco sopra un luogo vero. La carta del luogo, vista dall'alto, è stesa a terra
// in prospettiva; sopra ci sono cielo, sole, stelle e foschia. Un solo riquadro per tutto lo schermo.

uniform sampler2D ground : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 ground_size = vec2(540.0, 750.0);
// Larghezza dello schermo divisa per l'altezza, e altezza in pixel.
uniform float aspect = 0.5625;
uniform float pixels = 1920.0;
// Dov'è l'orizzonte, da 0 (in alto) a 1.
uniform float horizon = 0.46;
// Quanto è alta la telecamera, in carte.
uniform float height = 1.0;
uniform float travel = 0.0;
// 1 nello spazio: niente terra, la carta sta di fronte.
uniform float space = 0.0;
uniform vec3 zenith : source_color = vec3(0.12, 0.35, 0.65);
uniform vec3 rim : source_color = vec3(0.75, 0.88, 0.95);
uniform vec3 tint = vec3(1.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
// Centro in altezze di schermo dall'angolo in alto a sinistra, raggio.
uniform vec3 sun = vec3(0.4, 0.2, 0.03);
uniform float stars = 0.0;
uniform float haze = 1.0;
// 0 sui telefoni che faticano: una lettura della carta invece di due.
uniform float fine = 1.0;
// La Terra vista dalla Luna: centro e raggio, 0 se non c'è.
uniform vec3 earth = vec3(0.0);

float hash(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * (p.x + p.y));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// La carta si ripete a specchio: i bordi combaciano sempre.
vec2 mirrored(vec2 p) {
	return 1.0 - abs(mod(p, 2.0) - 1.0);
}

// Un punto della carta in una casella: ogni casella è la stessa carta, dritta o capovolta. Mai a specchio, che si nota.
vec3 tile(vec2 cell, vec2 f, float lod) {
	vec2 uv = 0.02 + f * 0.96;
	uv = mix(uv, 1.0 - uv, step(0.5, hash(cell + 5.1)));
	return textureLod(ground, uv, lod).rgb;
}

// La terra senza fine: le caselle si accavallano e si fondono lungo un bordo frastagliato, così non si vede né la riga né lo specchio.
const float OVER = 0.24;
vec3 land_at(vec2 p, float lod) {
	const float STEP = 1.0 - OVER;
	vec2 cell = floor(p / STEP);
	vec2 f = p - cell * STEP;
	float rough = noise(p * 9.0) * 0.5 + noise(p * 23.0) * 0.25 - 0.375;
	// Vicino all'inizio della casella c'è ancora la fine di quella prima.
	vec2 w = smoothstep(vec2(0.3), vec2(0.7), f / OVER + rough * 0.8);
	vec3 c = tile(cell, f, lod);
	if (w.x < 1.0) {
		c = mix(tile(cell - vec2(1.0, 0.0), f + vec2(STEP, 0.0), lod), c, w.x);
	}
	if (w.y < 1.0) {
		vec3 b = tile(cell - vec2(0.0, 1.0), f + vec2(0.0, STEP), lod);
		if (w.x < 1.0) {
			b = mix(tile(cell - vec2(1.0), f + vec2(STEP), lod), b, w.x);
		}
		c = mix(b, c, w.y);
	}
	return c;
}

vec3 star_field(vec2 p, float density) {
	vec2 cell = floor(p * density);
	float h = hash(cell + 3.7);
	vec2 at = vec2(hash(cell + 11.3), hash(cell + 27.1)) * 0.7 + 0.15;
	float d = length(fract(p * density) - at);
	float size = 0.03 + 0.07 * fract(h * 57.0);
	return vec3(0.85, 0.92, 1.0) * step(0.62, h) * smoothstep(size, 0.0, d) * (0.4 + 0.6 * fract(h * 91.0));
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float below = UV.y - horizon;
	vec3 c;
	if (space > 0.5) {
		// Le nebulose stanno lontane e quasi ferme, le stelle davanti scorrono a due velocità.
		vec2 q = vec2(p.x + travel * 0.02, p.y * ground_size.x / ground_size.y) / max(aspect, 0.72) + vec2(0.0, 0.06);
		c = textureLod(ground, mirrored(q), 0.0).rgb * 0.8;
		c += star_field(p + vec2(travel * 0.10, 0.0), 14.0) * 0.8 + star_field(p + vec2(travel * 0.3, 5.0), 7.0);
	} else if (below <= 0.0) {
		float up = clamp(-below / max(horizon, 0.01), 0.0, 1.0);
		c = mix(rim, zenith, 1.0 - pow(1.0 - up, 1.8));
		c += star_field(p + vec2(travel * 0.004, 0.0), 26.0) * stars * smoothstep(0.05, 0.5, up);
		float d = length(p - sun.xy);
		c += sun_color * (0.42 * exp(-d * 5.0) + 0.5 * exp(-d * 18.0)) * haze;
		c = mix(c, sun_color * 1.05, smoothstep(sun.z, sun.z - 0.004, d));
		if (earth.z > 0.0) {
			vec2 e = (p - earth.xy) / earth.z;
			float r = length(e);
			if (r < 1.0) {
				vec3 n = vec3(e, sqrt(1.0 - r * r));
				float land = smoothstep(0.52, 0.6, noise(e * 2.6 + 4.0) * 0.65 + noise(e * 6.0) * 0.35);
				float cloud = smoothstep(0.46, 0.72, noise(e * vec2(3.0, 7.0) + 9.0) * 0.6 + noise(e * vec2(9.0, 16.0)) * 0.4);
				vec3 globe = mix(mix(vec3(0.05, 0.22, 0.55), vec3(0.16, 0.38, 0.16), land), vec3(0.95), cloud * 0.8);
				float lit = clamp(dot(n, normalize(vec3(-0.7, -0.45, 0.45))), 0.0, 1.0);
				c = mix(c, globe * (0.03 + 1.25 * lit) + vec3(0.2, 0.45, 0.9) * pow(r, 6.0) * lit, smoothstep(1.0, 0.98, r));
			}
			c += vec3(0.15, 0.35, 0.8) * exp(-max(r - 1.0, 0.0) * 9.0) * step(1.0, r) * 0.5;
		}
	} else {
		float z = height / max(below, 0.002);
		vec2 at = vec2((p.x - aspect * 0.5) * z + travel, z * 1.15);
		// Quanti punti della carta cadono in un punto dello schermo, per scegliere la copia rimpicciolita giusta.
		float across = z / pixels * ground_size.x;
		float along = z * 1.15 / max(below, 0.002) / pixels * ground_size.x;
		float lod = max(0.0, log2(max(across, along / 3.0)));
		vec2 uv = vec2(at.x, at.y * ground_size.x / ground_size.y);
		vec2 step_v = vec2(0.0, along / ground_size.y / 4.0);
		vec3 land = land_at(uv - step_v * fine, lod);
		if (fine > 0.5) {
			land = (land + land_at(uv + step_v, lod)) * 0.5;
		}
		// Ombre delle nuvole che passano, più leggere lontano.
		float shade = noise(at * vec2(1.7, 1.3) + 7.0) * 0.65 + noise(at * 4.1) * 0.35;
		shade = smoothstep(0.42, 0.68, shade) * 0.42 * exp(-z * 0.12);
		// Ciò che fa luce da sé (lava, lampade, cristalli) non si spegne con il sole.
		float glow = smoothstep(0.62, 0.95, max(land.r, max(land.g, land.b)) - 0.35 * min(land.r, min(land.g, land.b)));
		land *= mix(tint * (1.0 - shade), vec3(1.05), glow);
		float far = 1.0 - exp(-pow(z * 0.085, 1.5) * haze);
		vec3 air = rim + sun_color * 0.35 * exp(-abs(p.x - sun.x) * 3.0) * haze;
		// Il riflesso del sole sulla strada verso l'orizzonte.
		land += sun_color * 0.16 * exp(-abs(p.x - sun.x) * 4.0) * smoothstep(0.35, 0.0, below) * haze;
		c = mix(land, air, far);
	}
	COLOR = vec4(c, 1.0);
}

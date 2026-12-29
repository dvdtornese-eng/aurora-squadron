// Parti comuni a tutti gli strati dello scenario: prospettiva, luce del teatro, ombre delle nuvole, foschia.
// Coordinate di mondo in unita' di gioco: x = 0 al centro del campo, y = distanza percorsa (cresce in avanti).

uniform vec2 cam;                       // centro dell'inquadratura, in coordinate di mondo
uniform vec2 view_size = vec2(360.0, 640.0);
uniform float persp = 0.0014;           // 1 / quota della camera: piu' un punto e' alto, piu' si allontana dal centro
uniform float clock;                    // secondi, senza salti quando il gioco si ferma

uniform sampler2D veil_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_tint = vec3(1.05, 1.02, 0.95);
uniform vec3 shade_tint = vec3(0.42, 0.49, 0.62);
uniform vec3 haze_color = vec3(0.72, 0.82, 0.88);
uniform float haze = 0.06;
uniform float mist = 0.0;               // banchi di nebbia nelle parti basse
uniform float cloud_shadow = 0.25;
uniform float saturation = 1.0;
uniform float flash = 0.0;              // lampo del temporale
uniform vec2 open_sea = vec2(1000000.0, 0.0);   // x: da qui in avanti la terra finisce e resta mare aperto; y: disegno della costa
uniform vec4 flare = vec4(0.0, 0.0, 1.0, 0.0);  // bengala appeso sul mare: x, y il punto illuminato, z raggio, w forza
const vec3 FLARE_COLOR = vec3(1.0, 0.90, 0.70);
const vec3 SUN = vec3(-0.4795, 0.5794, 0.6593);

float hills(float g) { return g * g * 160.0; }

// Punto di mondo -> coordinate locali del nodo (origine in alto a sinistra dell'inquadratura), per un oggetto a quota h.
vec2 project(vec2 world, float h) {
	vec2 p = (world - cam) * (1.0 + h * persp);
	return vec2(view_size.x * 0.5 + p.x, view_size.y * 0.5 - p.y);
}

// Quanto manca all'ultima costa: positivo prima, negativo al largo. Stessa formula di SceneryMap.sea_margin().
float sea_margin(vec2 w) {
	return open_sea.x + 110.0 + 30.0 * sin(w.x * 0.0123 + open_sea.y) + 19.0 * sin(w.x * 0.031 + open_sea.y * 1.7) + 9.0 * sin(w.x * 0.079 + open_sea.y * 2.3) - w.y;
}

float cloud_cover(vec2 world) {
	return textureLod(veil_tex, (world + vec2(clock * 3.0, -clock * 1.7)) / vec2(1024.0, -1024.0), 1.0).r;
}

// Luce, nuvole, foschia e colore del teatro. light: 0 ombra piena, 1 sole pieno. low: quanto il punto e' in basso (nebbia).
vec3 finish(vec3 c, float light, vec2 world, float low) {
	vec3 lit = mix(shade_tint, sun_tint, light * (1.0 - cloud_shadow * cloud_cover(world)));
	if (flare.w > 0.0) {
		float r = distance(world, flare.xy) / flare.z;
		lit += FLARE_COLOR * flare.w * (0.4 + 0.6 * light) * (1.0 - smoothstep(0.0, 1.0, r)) / (1.0 + r * r * 5.0);
	}
	c *= lit;
	c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, saturation);
	float fog = haze;
	if (mist > 0.0) {
		vec2 m = world * vec2(1.0, -1.0) / 819.2;
		fog += mist * low * smoothstep(0.35, 0.95, textureLod(veil_tex, m + clock * vec2(0.004, 0.003), 0.0).b + 0.3 * textureLod(veil_tex, m * 2.4 - clock * 0.006, 0.0).b);
	}
	c = mix(c, haze_color, clamp(fog, 0.0, 0.92));
	return c * (1.0 + flash * 0.7) + flash * vec3(0.04, 0.05, 0.08);
}

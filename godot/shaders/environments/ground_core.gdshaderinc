// Terreno e mare in un solo passaggio. QUALITY: 0 telefoni lenti, 1 media, 2 alta.
#include "scenery.gdshaderinc"

uniform sampler2D map_a : filter_linear, repeat_enable;      // costa, profondita'/quota, foresta, roccia/corallo
uniform sampler2D map_b : filter_linear, repeat_enable;      // normale, luce, terra battuta/frangente
uniform sampler2DArray soil_tex : filter_linear_mipmap, repeat_enable;   // 0 sabbia 1 erba 2 roccia 3 terra 4 chioma (o neve) 5 barriera
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D water_tex : filter_linear_mipmap, repeat_enable;
uniform float map_length = 8192.0;
uniform vec4 loops = vec4(0.0, 1.0, 0.0, 1.0);     // spostamento e verso (-1 specchiato) del giro attuale e del successivo
uniform float soil_lod = 0.5;
uniform float wave_lod = 1.0;

uniform float beach_width = 13.0;
uniform vec3 sand_tint = vec3(1.0);
uniform vec3 grass_tint = vec3(1.0);
uniform vec3 grass_tint_b = vec3(1.0);
uniform vec3 canopy_tint = vec3(1.0);
uniform vec3 rock_tint = vec3(1.0);
uniform float snow_line = 9999.0;       // sotto 9999 lo strato 4 e' neve, non foresta

uniform vec3 water_absorb = vec3(0.300, 0.072, 0.050);
uniform vec3 water_shallow = vec3(0.13, 0.48, 0.52);
uniform vec3 water_deep = vec3(0.045, 0.215, 0.330);
uniform vec3 sky_tint = vec3(0.62, 0.76, 0.86);
uniform vec3 glint_color = vec3(1.0, 0.97, 0.88);
uniform float glint = 0.6;
uniform float waves = 1.0;
uniform float whitecaps = 0.10;
uniform float caustics = 0.55;
uniform vec3 foam_color = vec3(0.95, 0.98, 0.97);
uniform vec3 river_color = vec3(0.11, 0.21, 0.20);

#ifdef STRANGE
// Mondi dopo l'esplosione: liquidi che fanno luce (lava, acido, energia) e vene luminose nel terreno.
uniform float molten = 0.0;             // quanta luce fa il liquido
uniform float crust = 0.0;              // 0 acqua percorsa da correnti luminose, 1 lava con la crosta
uniform vec3 hot_color = vec3(1.0, 0.34, 0.06);
uniform vec3 core_color = vec3(1.0, 0.86, 0.42);
uniform vec3 crust_color = vec3(0.10, 0.075, 0.075);
uniform float veins = 0.0;
uniform vec3 vein_color = vec3(0.30, 1.0, 0.45);
#endif

varying vec2 v_world;

vec2 map_uv(vec2 w) {
	float y = w.y; vec2 turn = loops.xy;
	if (y >= map_length) { y -= map_length; turn = loops.zw; }
	float u = (w.x * turn.y + turn.x) / 1024.0 + 0.5;
	return vec2(clamp(1.0 - abs(1.0 - mod(u, 2.0)), 0.001, 0.999), 1.0 - y / map_length);      // oltre il bordo la mappa si specchia
}
// Prima mappa, con la costa chiusa da open_sea: la terra scende a spiaggia, poi il fondale sprofonda.
vec4 coast(vec2 w) {
	vec4 a = textureLod(map_a, map_uv(w), 0.0);
	if (w.y > open_sea.x) {
		float m = sea_margin(w); bool land = a.r > 0.5;
		float depth = max(land ? 0.0 : a.g * a.g * 60.0, -m * 0.32);
		a.r = min(a.r, m / 128.0 + 0.5);
		if (a.r > 0.5) { a.g *= smoothstep(0.0, 34.0, m); a.b *= smoothstep(14.0, 34.0, m); }
		else { a = vec4(a.r, sqrt(min(depth, 60.0) / 60.0), 0.0, land ? 0.0 : a.a * smoothstep(-30.0, 20.0, m)); }
	}
	return a;
}
vec4 soil(float layer, vec2 w) { return textureLod(soil_tex, vec3(w * vec2(1.0, -1.0) / 256.0, layer), soil_lod); }
vec4 noise(vec2 w, float size) { return textureLod(noise_tex, w * vec2(1.0, -1.0) / size, 0.0); }
vec4 water(vec2 w, float size, vec2 drift) { return textureLod(water_tex, (w * vec2(1.0, -1.0) + drift * clock) / size, max(wave_lod + log2(128.0 / size), 0.0)); }

float canopy_cover(float density, float crown) { return smoothstep(0.0, 0.07, crown - 1.06 + density * 1.04); }

vec3 land_color(vec2 q, vec2 p, vec4 a, vec4 b, float d, vec4 n, vec4 n2, float h, out float light) {
	vec4 sand = soil(0.0, q); vec4 grass = soil(1.0, q);
	sand.rgb *= sand_tint; grass.rgb *= mix(grass_tint, grass_tint_b, smoothstep(0.30, 0.70, n.r));
	float bw = beach_width * (0.65 + 0.7 * n.r);
	vec3 c = mix(grass.rgb, sand.rgb, 1.0 - smoothstep(bw - 3.0, bw + 3.0, d + (grass.a - sand.a) * 5.0));
	if (b.a > 0.03) {
		vec4 dirt = soil(3.0, q);
		c = mix(c, dirt.rgb, smoothstep(0.30, 0.72, b.a + (dirt.a - 0.5) * 0.35 + (n2.g - 0.5) * 0.55));
	}
	if (a.a > 0.03) {
		vec4 rock = soil(2.0, q);
		c = mix(c, rock.rgb * rock_tint, smoothstep(0.30, 0.66, a.a + (rock.a - 0.5) * 0.5));
	}
	vec2 nn = b.rg * 2.0 - 1.0;
	light = clamp((dot(nn, SUN.xy) + sqrt(max(1.0 - dot(nn, nn), 0.0)) * SUN.z) / SUN.z, 0.0, 1.35) * b.b * 1.12;
	if (snow_line < 9000.0) {
		vec4 snow = soil(4.0, q);
		c = mix(c, snow.rgb, smoothstep(snow_line - 7.0, snow_line + 9.0, h + (n2.g - 0.5) * 26.0 + (n.r - 0.5) * 18.0 - a.a * 12.0 + nn.y * 16.0));
	} else {
#if QUALITY > 0
		// ombra della foresta sul terreno scoperto: si guarda verso il sole
		vec2 up = q + SUN.xy / SUN.z * 13.0;
		float shade_density = coast(up).b;
		if (shade_density > 0.05) light *= 1.0 - 0.62 * canopy_cover(shade_density, soil(4.0, up).a);
#endif
		if (a.b > 0.03) {
			vec4 crown = soil(4.0, q - p * (17.0 * persp));
			float k = canopy_cover(a.b + (n2.g - 0.5) * 0.22 * (1.0 - a.b), crown.a);
			c = mix(c, crown.rgb * canopy_tint * (0.86 + 0.34 * n.r), k);
			light = mix(light, min(light * 0.35 + 0.66, 1.1), k);
		}
	}
	return c * (0.93 + 0.14 * n.b);
}

vec3 water_color(vec2 q, vec2 p, vec4 a, vec4 b, float d, vec4 n, out float light) {
	float off = max(-d, 0.0);
	float depth = min(a.g * a.g * 60.0, off * 0.34);
	// ogni strato scivola piano per conto suo e tutti insieme restano fermi sul fondo: le onde cambiano forma sul posto. Se vanno
	// tutti dalla stessa parte l'acqua corre rispetto alla terra e sembra che si muova il mare, non l'aereo (lo misura prova_mare.gd)
	vec4 w1 = water(q, 128.0, vec2(-2.1, 1.5)); vec4 w3 = water(q.yx * vec2(1.0, -1.0), 409.6, vec2(-2.0, 1.6));
	vec2 slope = (w1.rg - 0.5) * 1.15 + (w3.rg - 0.5) * 1.5;
#if QUALITY > 0
	vec4 w2 = water(q + q.yx * vec2(0.375, -0.375), 51.2, vec2(1.3, -2.4));
	slope += (w2.rg - 0.5) * 0.75;
#else
	vec4 w2 = w1;
#endif
	slope *= waves; slope.y = -slope.y;
	// fondale: visto attraverso l'acqua, un po' piu' lontano e deformato dalle onde
	vec2 s = q + p * (depth * persp * 0.8) + slope * min(depth, 7.0) * 0.6;
	vec3 bed = soil(0.0, s).rgb * sand_tint;
	if (a.a > 0.02 && depth < 26.0) {
		vec4 reef = soil(5.0, s);
		bed = mix(bed, reef.rgb * 0.92, smoothstep(0.16, 0.44, a.a + (reef.a - 0.25) * 0.55));
	}
#if QUALITY > 1
	float ca = min(water(s, 64.0, vec2(1.8, 1.2)).b, water(s.yx, 51.2, vec2(1.6, 1.9)).b);
	bed *= 1.0 + caustics * b.b * (ca * 2.0 - 0.28) * exp(-depth * 0.16) * smoothstep(0.1, 1.6, depth);
#endif
	float silt = 1.0 - b.b;                 // acqua dolce e torbida: nei fiumi e alla foce
	vec3 T = exp(-mix(water_absorb, vec3(0.62, 0.50, 0.52), silt) * depth);
	vec3 body = mix(mix(water_shallow, water_deep, smoothstep(3.0, 34.0, depth)), river_color, silt) * (0.90 + 0.22 * n.r);
	vec3 c = bed * T + body * (1.0 - T);
	// superficie: cielo riflesso sulle facce opposte al sole, scintille nella zona del riflesso
	float facing = dot(slope, SUN.xy);
	c *= 1.0 + facing * 0.55;
	c = mix(c, sky_tint, clamp(0.05 + 0.13 * silt - facing * 0.22, 0.0, 0.34) * smoothstep(0.3, 9.0, depth + 2.0));   // l'acqua torbida si riconosce dal cielo che riflette
	float g = clamp(-dot(slope, vec2(-0.638, 0.770)) * 0.72 - dot(p, vec2(-0.638, 0.770)) * 0.0004, 0.0, 1.0);
	c += glint_color * glint * (g * g * g * 0.95 * smoothstep(0.30, 0.80, n.r + w3.a * 0.3) + g * 0.06);
	// schiuma: risacca sulla riva, onde che rompono sulla barriera, creste bianche al largo
	float tex = w2.a * 0.65 + w1.a * 0.35;
	float swash = 1.0 - smoothstep(0.2, 2.4 + 1.5 * sin(clock * 0.9 + n.r * 17.0), off);
	float roll = sin(off * 0.62 + clock * 1.25 + n.r * 14.0 + n.g * 3.0);
	float band = smoothstep(0.35, 1.0, roll) * exp(-off * 0.075) * smoothstep(1.0, 5.0, off);
	float surf = b.a * (0.72 + 0.28 * sin(clock * 1.1 + n.r * 24.0));
	float foam = max(swash * mix(0.85, 0.12, silt), smoothstep(0.62, 0.95, tex * 0.75 + band * 0.62) * smoothstep(0.0, 0.12, band) * 0.75 * b.b);
	foam = max(foam, smoothstep(0.48, 0.92, tex * 0.62 + surf * 0.72) * smoothstep(0.02, 0.3, surf));
#if QUALITY > 0
	if (whitecaps > 0.0) {
		// creste bianche: sul fronte ripido delle onde lunghe, a chiazze dove rinforza il vento; la trama le sfrangia in scia
		vec4 swell = water(q, 292.57143, vec2(1.2, -1.8));
		float front = dot(swell.rg - 0.5, vec2(0.55, 0.83)) + dot(w1.rg - 0.5, vec2(0.55, 0.83)) * 0.45;
		float crest = smoothstep(0.40 - whitecaps * 0.34, 0.92 - whitecaps * 0.42, front) * smoothstep(0.60 - whitecaps * 0.6, 0.90 - whitecaps * 0.45, n.r + n.g * 0.2);
		foam = max(foam, crest * smoothstep(0.90 - crest, 1.75 - crest, tex + 0.15) * smoothstep(8.0, 20.0, depth));
		c *= 1.0 + dot(swell.rg - 0.5, vec2(-0.48, -0.58)) * 0.5 * waves;
	}
#endif
	light = 1.0;
	return mix(c, foam_color, clamp(foam, 0.0, 0.95));
}

#ifdef STRANGE
// Correnti e crepe del liquido, 0..1: due reti di maglie che scivolano piano in versi opposti.
float currents(vec2 q, vec4 n) {
	vec2 bend = (n.rg - 0.5) * vec2(46.0, 60.0);
	float wide = textureLod(water_tex, ((q + bend) * vec2(1.0, -1.0) + vec2(1.1, 0.8) * clock) / 341.33333, 0.0).b;
	float fine_net = textureLod(water_tex, ((q.yx - bend) * vec2(1.0, -1.0) - vec2(0.9, 1.0) * clock) / 146.28571, 0.5).b;
	return clamp(wide * 1.05 + fine_net * mix(0.30, 0.55, crust) * (0.35 + wide), 0.0, 1.0);
}
// Lava: zolle scure e, fra una e l'altra, il fuoco. Vicino alla riva la crosta è chiusa. a: quanto è calda, 0..1.
vec4 lava(vec2 q, float d, vec4 n, vec4 n2) {
	float off = max(-d, 0.0);
	float open = smoothstep(0.52, 0.80, n.r + 0.10 * sin(clock * 0.35 + q.y * 0.012)) * smoothstep(10.0, 26.0, off);
	float heat = clamp(currents(q, n) * (0.75 + 0.6 * n.b) + open * (0.55 + 0.5 * n2.g), 0.0, 1.0) * smoothstep(0.0, 7.0, off);
	vec4 w = water(q, 128.0, vec2(-0.7, 0.5));
	vec3 plate = crust_color * (0.55 + 1.1 * n2.g) * (1.0 + dot(w.rg - 0.5, vec2(-0.9, 1.1)));
	return vec4(plate, heat);
}
vec3 fire(float heat) { return mix(hot_color * vec3(0.55, 0.30, 0.30), mix(hot_color, core_color, smoothstep(0.55, 1.0, heat)), smoothstep(0.10, 0.60, heat)) * smoothstep(0.06, 0.55, heat); }
#endif

void vertex() {
	v_world = vec2(cam.x + VERTEX.x - view_size.x * 0.5, cam.y - VERTEX.y + view_size.y * 0.5);
}

void fragment() {
	vec2 q = v_world; vec2 p = v_world - cam;
	vec4 a = coast(q);
#if QUALITY > 0
	// rilievo in parallasse: si cerca il punto della mappa che, alla sua quota, cade proprio qui
	for (int i = 0; i < QUALITY + 1; i++) {
		if (a.g < 0.12 || a.r < 0.5) break;
		float hh = hills(a.g) * persp; q = cam + p / (1.0 + hh); a = coast(q);
	}
#endif
	vec4 b = textureLod(map_b, map_uv(q), 0.0);
	b.r = 0.5 + (b.r - 0.5) * (q.y >= map_length ? loops.w : loops.y);
	if (q.y > open_sea.x && a.r <= 0.5) {
		float keep = textureLod(map_a, map_uv(q), 0.0).r > 0.5 ? 0.0 : smoothstep(-40.0, 0.0, sea_margin(q));
		b = vec4(0.5, 0.5, mix(1.0, b.b, keep), b.a * keep);          // al largo niente limo e niente frangenti
	}
	// tutte le ripetizioni stanno un numero intero di volte in 4096 unità: a fine giro di mappa la trama non salta
	vec4 n = noise(q, 204.8); vec4 n2 = textureLod(noise_tex, q * vec2(1.0, -1.0) / 51.2, 1.0);
	float d = (a.r - 0.5) * 128.0 + (n.g - 0.5) * 4.5 + (n2.g - 0.5) * 3.0;
	float light; vec3 c; float low = 1.0;
#ifdef STRANGE
	vec3 glow = vec3(0.0);
#endif
	if (d > 0.0) {
		float h = hills(a.g);
		c = land_color(q, p, a, b, d, n, n2, h, light);
		c *= mix(vec3(0.66, 0.64, 0.62), vec3(1.0), smoothstep(0.4, 3.6 + 1.4 * sin(clock * 0.9 + n.r * 17.0), d));   // sabbia bagnata
		c = mix(c, foam_color, (1.0 - smoothstep(0.0, 0.9, d)) * 0.8 * (1.0 - b.a));
		low = 1.0 - smoothstep(6.0, 60.0, h);
#ifdef STRANGE
		// il liquido illumina la riva; le vene seguono le creste del rumore, più fitte sulla roccia, e battono piano
		glow = hot_color * molten * exp(-d * 0.085) * 0.42 * smoothstep(-1.0, 1.0, d);
		if (veins > 0.0) {
			float net = textureLod(noise_tex, (q + (n.rg - 0.5) * 40.0) * vec2(1.0, -1.0) / 341.33333, 0.0).b;
			float run = smoothstep(0.80, 0.97, net) + 0.22 * smoothstep(0.55, 0.95, net);
			float beat = 0.62 + 0.38 * sin(clock * 1.5 + q.y * 0.018 + n.r * 5.0);
			glow += vein_color * run * beat * veins * smoothstep(0.34, 0.62, n.r * 0.6 + a.a * 0.5 + 0.12) * smoothstep(2.0, 16.0, d) * (1.0 - 0.8 * a.b);
		}
#endif
	} else {
#ifdef STRANGE
		if (crust > 0.5) {
			vec4 l = lava(q, d, n, n2);
			c = l.rgb; light = 1.0; low = 0.0;
			glow = fire(l.a) * molten;
		} else {
			c = water_color(q, p, a, b, d, n, light);
			// le correnti scorrono a banchi larghi: in mezzo il liquido resta scuro e calmo, e i colpi si leggono
			float run = currents(q, n); float bank = smoothstep(0.50, 0.78, textureLod(noise_tex, q.yx * vec2(1.0, -1.0) / 682.66667, 0.0).r + (n.g - 0.5) * 0.25);
			glow = mix(hot_color, core_color, run * run) * molten * (run * run * (0.10 + 0.62 * bank) + 0.55 * exp(d * 0.13)) * smoothstep(0.0, 1.5, -d);
		}
#else
		c = water_color(q, p, a, b, d, n, light);
#endif
	}
	COLOR = vec4(finish(c, light, q, low), 1.0);
#ifdef STRANGE
	COLOR.rgb += glow * (1.0 - haze);
#endif
}

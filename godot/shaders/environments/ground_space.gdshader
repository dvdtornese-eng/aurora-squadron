shader_type canvas_item;
// Spazio profondo, al posto del terreno: nebulosa, stelle e un pianeta a giro di mappa. Ogni strato avanza più piano di quello davanti;
// gli spostamenti stanno un numero intero di volte in un giro da 4096 unità, così alla giunzione non salta niente.
#include "scenery.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 loops = vec4(0.0, 1.0, 0.0, 1.0);
uniform vec3 hot_color = vec3(0.45, 0.10, 0.55);       // nebulosa
uniform vec3 core_color = vec3(0.10, 0.55, 0.75);
uniform vec3 vein_color = vec3(1.0, 0.45, 0.15);       // crepe del pianeta ferito
uniform float veins = 1.0;

varying vec2 v_world;

vec3 dice(vec2 i) {
	vec3 p = fract(vec3(i.xyx) * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}
// Una stella per casella, non in tutte; rows: ogni quante file il disegno si ripete.
vec3 stars(vec2 q, float cell, float rows, float share, float size) {
	vec2 i = floor(q / cell); vec2 f = q - i * cell; vec3 r = dice(vec2(i.x, mod(i.y, rows)) + rows);
	float d = distance(f, cell * (0.2 + 0.6 * r.xy)); float on = step(1.0 - share, r.z); float s = size * (0.5 + r.x);
	return mix(vec3(0.62, 0.78, 1.0), vec3(1.0, 0.86, 0.68), r.y) * on * (smoothstep(s, 0.0, d) + 0.28 * smoothstep(s * 4.0, 0.0, d) * r.x) * (0.75 + 0.25 * sin(clock * (1.0 + r.y * 2.0) + r.x * 40.0));
}
vec4 cloud(vec2 q, float size) { return textureLod(noise_tex, q * vec2(1.0, -1.0) / size, 0.0); }

// Il pianeta, già opaco dove a = 1. side: nei giri pari il gigante con l'anello, nei dispari la Terra spaccata.
vec4 planet(vec2 d, float R, float side) {
	float r = length(d) / R; vec4 o = vec4(0.0);
	vec2 t = vec2(d.x * 0.94 + d.y * 0.34, d.y * 0.94 - d.x * 0.34) / R; float ring = length(t * vec2(1.0, 3.4));
	if (r < 1.0) {
		vec3 n = vec3(d / R, sqrt(1.0 - r * r)); float sun = clamp(dot(n, SUN) * 1.25 + 0.06, 0.0, 1.0); vec3 c;
		if (side > 0.0) {
			vec4 w = cloud(d / (0.6 + 0.4 * n.z), 300.0); vec4 k = cloud(vec2(t.x * 26.0, t.y * 300.0 + (w.r - 0.5) * 26.0) * (1.0 + 0.4 * (1.0 - n.z)), 512.0);
			c = mix(vec3(0.70, 0.42, 0.28), vec3(0.90, 0.72, 0.52), smoothstep(0.25, 0.75, k.r + (w.g - 0.5) * 0.2)); c = mix(c, vec3(0.50, 0.25, 0.30), smoothstep(0.50, 0.95, k.g) * 0.7);
			sun *= 1.0 - 0.45 * smoothstep(0.10, 0.0, abs(abs(t.y + 0.10) - 0.03));
		} else {
			vec4 k = cloud(d / (0.55 + 0.45 * n.z) + 90.0, 420.0); vec4 w = cloud(d / (0.55 + 0.45 * n.z) - clock * 0.5, 260.0);
			c = mix(vec3(0.03, 0.12, 0.26), mix(vec3(0.20, 0.17, 0.11), vec3(0.12, 0.22, 0.10), k.g), smoothstep(0.48, 0.54, k.r)); c = mix(c, vec3(0.85, 0.88, 0.92), smoothstep(0.55, 0.85, w.r) * 0.75);
		}
		c = c * sun * 1.15 + c * vec3(0.05, 0.06, 0.12);
		if (side < 0.0) {
			float crack = cloud(d / (0.55 + 0.45 * n.z) + 30.0, 360.0).b;
			c += vein_color * veins * (smoothstep(0.86, 0.97, crack) + 0.22 * smoothstep(0.62, 0.95, crack)) * (0.8 + 0.2 * sin(clock * 1.3)) * (1.0 - 0.4 * sun);
		}
		float rim = pow(1.0 - n.z, 3.0); c += (side > 0.0 ? vec3(0.95, 0.62, 0.40) : vec3(0.30, 0.62, 1.0)) * rim * (0.15 + sun * 0.8);
		o = vec4(c, smoothstep(1.0, 0.99, r));
	} else {
		o = vec4((side > 0.0 ? vec3(0.95, 0.62, 0.40) : vec3(0.30, 0.62, 1.0)) * 0.30 * exp(-(r - 1.0) * 14.0) * clamp(dot(vec3(d / (R * r), 0.0), SUN) + 0.6, 0.0, 1.0), 0.0);
	}
	if (side > 0.0 && ring > 1.25 && ring < 2.05 && (r > 1.0 || t.y < 0.0)) {
		float g = 0.35 + 0.65 * cloud(vec2(ring * 260.0, 40.0), 512.0).g; g *= smoothstep(1.25, 1.32, ring) * smoothstep(2.05, 1.95, ring) * (1.0 - 0.8 * smoothstep(0.03, 0.0, abs(ring - 1.68)));
		float dark = r > 1.0 && dot(d, SUN.xy) < 0.0 && abs(dot(d, vec2(SUN.y, -SUN.x))) < R * 0.75 ? 0.25 : 1.0;
		o = mix(o, vec4(vec3(0.86, 0.74, 0.60) * dark, 1.0), g * 0.72);
	}
	return o;
}

void vertex() {
	v_world = vec2(cam.x + VERTEX.x - view_size.x * 0.5, cam.y - VERTEX.y + view_size.y * 0.5);
}

void fragment() {
	vec2 p = v_world - cam; vec2 near = p + cam * 0.25; vec2 far = p + cam * 0.125;
	vec4 a = cloud(near, 1024.0); vec4 b = cloud(far.yx + 70.0, 512.0); vec4 e = cloud(near + (a.rg - 0.5) * 90.0, 341.33333);
	float gas = smoothstep(0.42, 0.95, a.r * 0.75 + b.r * 0.45); float wisp = e.b * e.b;
	vec3 c = mix(vec3(0.010, 0.013, 0.034), vec3(0.030, 0.020, 0.062), b.g);
	c += mix(hot_color, core_color, smoothstep(0.35, 0.65, b.r)) * gas * (0.20 + 0.50 * wisp) + core_color * gas * gas * wisp * wisp * 0.35;
	c *= 1.0 - 0.55 * smoothstep(0.60, 0.85, e.r) * gas;                    // polvere scura davanti al gas
	c += stars(far, 16.0, 32.0, 0.30, 0.9) * 0.55 + stars(near + 7.0, 32.0, 32.0, 0.34, 1.5) + stars(near * 1.0 + 19.0, 128.0, 8.0, 0.5, 2.6);
	float side = loops.y; vec4 o = planet(near - vec2(74.0 * side + 0.25 * cam.x, 540.0), side > 0.0 ? 96.0 : 128.0, side);
	c = mix(c, vec3(0.0), o.a) + o.rgb * mix(1.0, o.a, step(0.001, o.a));
	COLOR = vec4(c, 1.0);
}

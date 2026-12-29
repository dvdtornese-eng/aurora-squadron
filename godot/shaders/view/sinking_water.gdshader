shader_type canvas_item;
// L'acqua attorno a una nave che affonda: chiazza di nafta che si allarga, ribollire di schiuma e bolle.
render_mode blend_mix, unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 box = vec2(100.0, 200.0);
uniform vec2 hull = vec2(30.0, 120.0);   // larghezza e lunghezza
uniform float cut = 0.0;
uniform float age = 0.0;
uniform float sink = 0.0;       // da 0 a 1 durante l'affondamento
uniform float fade = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec4 tint = COLOR;
	vec2 p = (UV - 0.5) * box;
	float hw = hull.x * 0.5;
	float scale = 40.0 + hull.y * 0.35;
	vec4 slow = texture(noise_tex, p / (scale * 1.7) + seed + vec2(0.0, age * 0.006));
	vec2 warp = slow.rg - 0.5;
	vec4 lace = texture(noise_tex, p / (scale * 0.62) + warp * 0.35 + seed * 2.0 + vec2(age * 0.012, -age * 0.02));
	vec4 fine = texture(noise_tex, p / (scale * 0.27) - warp * 0.5 + vec2(-age * 0.05, age * 0.03));

	// Nafta: parte dalla frattura e si allarga, con i margini frastagliati.
	float grow = 1.0 - exp(-age * 0.45);
	vec2 o = (p - vec2(warp.x * hw * 2.4, cut + warp.y * hull.y * 0.3)) / vec2(hw * (0.9 + 1.3 * grow), hull.y * (0.18 + 0.36 * grow));
	float r = length(o) + warp.x * 0.9 + (lace.r - 0.5) * 0.6;
	float oil = (1.0 - smoothstep(0.35, 1.25, r)) * (0.55 + 0.45 * smoothstep(0.2, 0.7, lace.r)) * smoothstep(0.0, 1.2, age);
	float sheen = smoothstep(0.45, 0.85, fine.r) * min(1.0, oil * 1.4);

	// Schiuma che ribolle lungo lo scafo: forte mentre va sotto, poi si disfa in chiazze.
	vec2 h = vec2(p.x / (hw * 1.15 + 3.0), p.y / (hull.y * 0.56));
	float around = length(h) + (lace.r - 0.5) * 0.5 + warp.y * 0.5;
	float ring = 1.0 - smoothstep(0.35, 1.15, around);
	float heart = 1.0 - smoothstep(0.0, hull.y * 0.28, abs(p.y - cut) + abs(p.x) * 0.8);
	float power = smoothstep(0.05, 1.1, age) * (1.0 - 0.75 * smoothstep(0.75, 1.25, sink));
	float dens = max(ring * 0.62, heart * 0.95) * power * (1.0 - smoothstep(0.6, 1.0, 1.0 - fade));
	float foam = smoothstep(1.02 - dens, 1.30 - dens * 0.7, lace.b * 0.75 + fine.g * 0.35) * min(1.0, dens * 2.0);

	float day = smoothstep(0.80, 0.97, dot(tint.rgb, vec3(0.299, 0.587, 0.114)));
	float border = 1.0 - smoothstep(0.78, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	float a0 = oil * 0.52;
	vec3 col = mix(vec3(0.012, 0.018, 0.022), vec3(0.10, 0.11, 0.13), sheen) * a0;
	float a = a0;
	float a1 = dens * 0.30 * (0.6 + 0.8 * slow.r);
	col = vec3(0.24, 0.55, 0.58) * tint.rgb * a1 + col * (1.0 - a1);
	a = a1 + a * (1.0 - a1);
	float a2 = foam * 0.90 * mix(0.68, 1.0, day);
	col = mix(vec3(0.68, 0.81, 0.84), vec3(0.95, 0.98, 0.98), fine.g) * tint.rgb * a2 + col * (1.0 - a2);
	a = a2 + a * (1.0 - a2);
	COLOR = vec4(col / max(a, 0.001), a * border * fade * tint.a);
}

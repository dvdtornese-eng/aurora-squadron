shader_type canvas_item;
// Colonna di fumo di un relitto, piegata dal vento. UV.y: 0 base, 1 cima.
#include "scenery.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 origin;
uniform vec3 tint = vec3(1.0);           // colore del fumo: gas, vapore, spore
varying vec2 v_world;

void vertex() {
	v_world = origin + VERTEX;
	VERTEX = project(v_world, UV.y * UV.y * 150.0);
}

void fragment() {
	float t = UV.y; float seed = COLOR.r * 7.0;
	vec2 uv = vec2(UV.x * 0.55 + seed, t * 0.9 - clock * 0.075);
	float n = texture(noise_tex, uv).r * 0.65 + texture(noise_tex, uv * 2.3 + 0.37 + vec2(0.0, -clock * 0.05)).g * 0.35;
	float width = mix(0.13, 0.80, pow(t, 0.75)); float x = abs(UV.x * 2.0 - 1.0 + (texture(noise_tex, vec2(seed, t * 0.4 - clock * 0.04)).r - 0.5) * 0.5 * t);
	float body = 1.0 - smoothstep(width * 0.25, width, x + (0.5 - n) * width * 1.3);
	float a = body * smoothstep(0.0, 0.05, t) * pow(1.0 - t, 1.2) * smoothstep(0.18, 0.6, n + 0.25) * COLOR.a;
	vec3 c = mix(vec3(0.10, 0.10, 0.11), vec3(0.40, 0.41, 0.43), t * 0.8 + (n - 0.5) * 0.7) * tint;
	c = finish(c, 1.0, v_world, 0.0);
	// fiamme alla base: lingue che salgono, chiare al centro; fanno luce da sole, quindi restano vive anche di notte e in burrasca
	float tongue = texture(noise_tex, vec2(UV.x * 1.5 + seed, t * 1.7 - clock * 0.42)).g * 0.6 + n * 0.4;
	float fire = COLOR.g * (1.0 - smoothstep(0.05, 0.19, t + (0.5 - tongue) * 0.34)) * (1.0 - smoothstep(0.05, 0.22, x));
	c = mix(c, mix(vec3(0.80, 0.24, 0.05), vec3(1.0, 0.74, 0.34), smoothstep(0.42, 0.66, tongue - t * 1.4)), fire);
	COLOR = vec4(c, max(a, fire * smoothstep(0.0, 0.03, t)));
}

shader_type canvas_item;
// Onde d'urto a schermo: l'immagine si deforma lungo un anello, con una leggera separazione dei colori e
// l'aria calda che tremola dentro. Il rettangolo è visibile solo mentre c'è almeno un'onda.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 waves[6];      // centro (UV), raggio (in altezze di schermo), forza
uniform vec2 shape[6];      // spessore dell'anello, calore interno
uniform int wave_count = 0;
uniform float aspect = 0.5625;
uniform float now = 0.0;

void fragment() {
	vec2 offset = vec2(0.0);
	float split = 0.0;
	for (int i = 0; i < wave_count; i++) {
		vec2 d = (SCREEN_UV - waves[i].xy) * vec2(aspect, 1.0);
		float r = length(d);
		vec2 dir = d / max(r, 0.0001);
		float x = (r - waves[i].z) / shape[i].x;
		float ring = exp(-x * x) * -x;
		offset += dir * ring * waves[i].w;
		split += exp(-x * x) * waves[i].w * 0.20;
		float inside = (1.0 - smoothstep(waves[i].z * 0.3, max(waves[i].z, 0.001), r)) * shape[i].y;
		offset += vec2(sin(d.y * 95.0 + now * 21.0), cos(d.x * 88.0 - now * 18.0)) * inside * 0.0016;
	}
	offset.x /= aspect;
	// Vicino ai bordi la deformazione si spegne: fuori dallo schermo non c'è immagine da cui leggere.
	vec2 border = min(SCREEN_UV, 1.0 - SCREEN_UV);
	offset *= smoothstep(0.0, 0.05, min(border.x, border.y));
	vec2 uv = SCREEN_UV - offset;
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	if (split > 0.0004) {
		vec2 s = vec2(split / aspect, split) * 0.5;
		c.r = textureLod(screen, uv + s, 0.0).r;
		c.b = textureLod(screen, uv - s, 0.0).b;
	}
	COLOR = vec4(c, 1.0);
}

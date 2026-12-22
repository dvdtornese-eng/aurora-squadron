shader_type canvas_item;
// Nuvole singole: colore del teatro, dissolvenza ai bordi del campo decisa dallo script con modulate.
uniform vec3 lit = vec3(1.0);
uniform vec3 dark = vec3(0.62, 0.70, 0.80);
uniform float flash = 0.0;
uniform float softness = 0.0;
uniform vec2 clear_at = vec2(-9999.0);   // attorno al giocatore la nuvola si apre
varying vec4 v_mod;
varying vec2 v_pos;

void vertex() {
	v_mod = COLOR;
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = softness > 0.0 ? textureLod(TEXTURE, UV, softness) : texture(TEXTURE, UV);
	float l = smoothstep(0.35, 0.92, c.g);
	COLOR = vec4(mix(dark, lit, l) * (1.0 + flash * 1.3), c.a * mix(0.12, 1.0, smoothstep(26.0, 105.0, distance(v_pos, clear_at)))) * v_mod;
}

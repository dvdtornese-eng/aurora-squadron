shader_type canvas_item;
// Ombra a terra di un aereo: la sagoma dello sprite, nera e sfocata quanto è alta la quota.
uniform float strength : hint_range(0.0, 1.0) = 0.34;
uniform float blur = 2.4;

void fragment() {
	float a = 0.0;
	vec2 px = TEXTURE_PIXEL_SIZE * exp2(blur);
	for (int i = 0; i < 4; i++) {
		vec2 o = vec2(i < 2 ? -0.5 : 0.5, (i & 1) == 0 ? -0.5 : 0.5);
		a += textureLod(TEXTURE, UV + o * px, blur).a;
	}
	COLOR = vec4(0.01, 0.03, 0.06, a * 0.25 * strength * COLOR.a);
}

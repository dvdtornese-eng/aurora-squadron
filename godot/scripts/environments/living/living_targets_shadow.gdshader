shader_type canvas_item;
// Ombre portate dei bersagli: l'atlante delle ombre ha un solo canale.

uniform vec4 shadow_color : source_color = vec4(0.03, 0.07, 0.14, 0.46);

void fragment() {
	float s = texture(TEXTURE, UV).r;
	COLOR = vec4(shadow_color.rgb, s * shadow_color.a * COLOR.a);
}

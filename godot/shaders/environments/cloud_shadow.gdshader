shader_type canvas_item;
// Ombra a terra di una nuvola: stessa sagoma, molto sfocata.
void fragment() { COLOR = vec4(0.02, 0.05, 0.11, smoothstep(0.0, 0.9, textureLod(TEXTURE, UV, 3.5).a) * COLOR.a); }

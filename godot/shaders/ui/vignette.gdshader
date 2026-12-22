shader_type canvas_item;
// Bordo dello schermo tinto quando si viene colpiti o si vola con l'ultimo aereo, e lampo bianco a tutto schermo.

uniform vec4 tint : source_color = vec4(0.85, 0.12, 0.08, 1.0);
uniform float edge = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = max(abs(p.x), abs(p.y)) * 0.55 + length(p) * 0.45;
	float a = smoothstep(0.55, 1.25, d) * edge;
	float total = max(a, flash);
	COLOR = vec4(mix(tint.rgb, vec3(1.0, 0.97, 0.88), flash / max(total, 0.001)), total);
}

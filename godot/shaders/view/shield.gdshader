shader_type canvas_item;
render_mode blend_add;
// Bolla dello scudo: bordo luminoso, trama che scorre, lampeggia quando sta per finire.
uniform vec4 tint : source_color = vec4(0.35, 0.78, 1.0, 1.0);
uniform float energy : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rim = smoothstep(0.72, 0.94, r) * (1.0 - smoothstep(0.95, 1.0, r));
	float a = atan(p.y, p.x);
	float band = 0.5 + 0.5 * sin(a * 3.0 + TIME * 2.2) * sin(r * 14.0 - TIME * 5.0);
	float shine = (1.0 - smoothstep(0.0, 0.55, distance(p, vec2(-0.38, -0.45)))) * 0.35;
	float inside = (1.0 - smoothstep(0.2, 1.0, r)) * 0.05;
	COLOR = vec4(tint.rgb, (rim * (0.55 + 0.45 * band) + shine * step(r, 0.95) + inside) * energy);
}

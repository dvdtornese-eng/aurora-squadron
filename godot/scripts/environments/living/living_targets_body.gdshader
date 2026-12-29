shader_type canvas_item;
// Bersagli dello scenario (LivingTargets): la stessa luce degli oggetti del teatro, appena più viva perché si notino.

uniform vec3 light = vec3(1.0);
uniform vec3 haze_color = vec3(0.72, 0.82, 0.88);
uniform float haze = 0.05;
uniform float saturation = 1.0;

void fragment() {
	vec4 c = COLOR;
	c.rgb *= light;
	float grey = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb = mix(vec3(grey), c.rgb, saturation);
	c.rgb = mix(c.rgb, haze_color, haze);
	COLOR = c;
}

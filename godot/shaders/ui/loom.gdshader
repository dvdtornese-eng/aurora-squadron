shader_type canvas_item;
render_mode unshaded;
// Una sagoma enorme nel cielo delle scene: del ritratto si vedono la testa scura e gli occhi, i bordi si perdono nell'aria.

uniform float shown = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = (UV - vec2(0.5, 0.42)) * vec2(2.0, 1.75);
	float mask = smoothstep(1.0, 0.45, length(p));
	float eyes = smoothstep(0.45, 0.8, c.r) * smoothstep(0.3, 0.2, abs(UV.x - 0.5));
	COLOR = vec4(c.rgb * (1.0 + 0.6 * eyes), clamp(mask * 0.72 + eyes, 0.0, 1.0) * shown);
}

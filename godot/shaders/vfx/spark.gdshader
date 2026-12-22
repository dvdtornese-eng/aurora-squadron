shader_type canvas_item;
// Scintille e braci: strisce luminose orientate lungo la velocità, che rallentano, si accorciano e si raffreddano.
render_mode unshaded, blend_add, skip_vertex_transform;
#include "field.gdshaderinc"

uniform float hdr_gain = 1.0;
varying flat vec4 v_color;
varying flat float v_t;
varying vec2 v_p;
varying flat float v_round;

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // spessore, allungamento (secondi di scia), attrito, seme
	vec2 vel = p.velocity * exp(-d.z * p.age);
	float speed = length(vel);
	vec2 dir = speed > 0.001 ? vel / speed : vec2(0.0, 1.0);
	float width = p.alive ? d.x * (1.0 - 0.65 * p.t * p.t) : 0.0;
	float len = max(speed * d.y, width);
	vec2 pos = p.origin + vfx_drag(p.velocity, p.age, d.z);
	// tremolio dell'aria calda
	pos += vec2(sin(p.age * 11.0 + d.w * 40.0), cos(p.age * 13.0 + d.w * 70.0)) * p.t * d.x * 1.5;
	pos += dir * (VERTEX.y * len - len) * sign(width) + vec2(-dir.y, dir.x) * VERTEX.x * width;
	VERTEX = vfx_to_layer(pos);
	v_p = UV * 2.0 - 1.0;
	v_t = clamp(p.t, 0.0, 1.0);
	v_round = clamp(width / max(len, 0.0001), 0.0, 1.0);
	float flicker = 0.75 + 0.25 * sin(p.age * 60.0 + d.w * 100.0);
	v_color = vec4(COLOR.rgb, COLOR.a * flicker);
}

void fragment() {
	float across = 1.0 - abs(v_p.x);
	float head = smoothstep(-1.0, 0.75, v_p.y) * (1.0 - smoothstep(mix(0.8, 0.0, v_round), 1.0, v_p.y));
	float body = across * across * mix(head, 1.0 - smoothstep(0.0, 1.0, length(v_p)), v_round * v_round);
	float cool = v_t * v_t;
	vec3 c = mix(v_color.rgb, v_color.rgb * vec3(1.0, 0.36, 0.12), cool);
	c = mix(c, vec3(1.0), smoothstep(0.55, 1.0, body) * (1.0 - v_t));
	COLOR = vec4(c * hdr_gain, body * v_color.a * (1.0 - cool * v_t));
}

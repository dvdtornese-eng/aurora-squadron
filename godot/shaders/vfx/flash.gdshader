shader_type canvas_item;
// Lampi e bagliori sommati: alone, stella del nucleo, vampata di canna, cerchio pieno.
render_mode unshaded, blend_add, skip_vertex_transform;
#include "field.gdshaderinc"

uniform float hdr_gain = 1.0;
varying flat vec4 v_color;
varying flat vec3 v_info;   // tipo, età, seme
varying vec2 v_p;

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // raggio iniziale, raggio finale, rotazione, tipo + seme
	float radius = p.alive ? mix(d.x, d.y, 1.0 - pow(1.0 - clamp(p.t, 0.0, 1.0), 3.0)) : 0.0;
	float kind = floor(d.w + 0.001);
	vec2 q = VERTEX;
	if (kind == 2.0) {
		q = vec2(q.x * 0.55, q.y - 0.86); // la vampata parte dalla bocca dell'arma, verso −Y
	}
	VERTEX = vfx_to_layer(p.origin + p.velocity * p.age + vfx_rotate(q, d.z) * radius);
	v_p = UV * 2.0 - 1.0;
	v_info = vec3(kind, clamp(p.t, 0.0, 1.0), d.w - kind);
	v_color = COLOR;
}

void fragment() {
	float r = length(v_p);
	float fade = 1.0 - v_info.y;
	float soft = max(1.0 - r, 0.0);
	float i = 0.0;
	if (v_info.x < 0.5) {            // 0 alone morbido
		i = soft * soft * soft * fade * fade;
	} else if (v_info.x < 1.5) {     // 1 stella del nucleo
		float a = atan(v_p.y, v_p.x);
		float n = 0.5 + 0.5 * sin(a * 7.0 + v_info.z * 60.0) * sin(a * 4.0 - v_info.z * 90.0);
		float ray = smoothstep(0.35 + 0.65 * n * n, 0.0, r);
		i = (ray * 0.9 + 0.35 * soft * soft / (r * 6.0 + 0.25)) * fade * soft;
	} else if (v_info.x < 2.5) {     // 2 vampata di canna (punta in alto nel quad)
		float y = (1.0 - UV.y);
		float w = mix(0.16, 0.62, smoothstep(0.0, 0.45, y)) * (1.0 - smoothstep(0.42, 1.0, y));
		float lick = vfx_noise(vec2(v_p.x * 5.0 + v_info.z * 90.0, y * 6.0 - v_info.y * 9.0));
		i = smoothstep(w, w * 0.15, abs(v_p.x) + lick * 0.16) * smoothstep(1.0, 0.25, y + lick * 0.35) * fade * 1.5;
	} else {                          // 3 nucleo pieno
		i = smoothstep(1.0, 0.72, r) * fade * fade;
	}
	vec3 c = mix(v_color.rgb, vec3(1.0, 0.97, 0.9), clamp(i * 1.2 - 0.35, 0.0, 1.0));
	COLOR = vec4(c * i * hdr_gain, v_color.a);
}

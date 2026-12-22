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
	vec2 local = VERTEX;            // ottagono attorno al cerchio di raggio 1
	vec2 q = local;
	if (kind == 0.0) {
		// L'alone si spegne col cubo della distanza: si disegna solo fin dove cambia almeno mezzo livello di colore.
		float fade = 1.0 - clamp(p.t, 0.0, 1.0);
		float peak = max(max(COLOR.r, COLOR.g), COLOR.b) * COLOR.a * hdr_gain * fade * fade;
		local *= 1.0 - pow(min(0.00196 / max(peak, 0.00001), 1.0), 0.3333);
		q = local;
	} else if (kind == 2.0) {
		local = clamp(local * 2.5, -1.0, 1.0);             // la vampata riempie un rettangolo stretto, non un cerchio
		local.x *= 0.63;
		q = vec2(local.x * 0.55, local.y - 0.86); // la vampata parte dalla bocca dell'arma, verso −Y
	}
	VERTEX = vfx_to_layer(p.origin + p.velocity * p.age + vfx_rotate(q, d.z) * radius);
	v_p = local;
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
		float ray = 1.0 - smoothstep(0.0, 0.35 + 0.65 * n * n, r);
		i = (ray * 0.9 + 0.35 * soft * soft / (r * 6.0 + 0.25)) * fade * soft;
	} else if (v_info.x < 2.5) {     // 2 vampata di canna (punta in alto nel quad)
		float y = 0.5 - 0.5 * v_p.y;
		float w = mix(0.16, 0.62, smoothstep(0.0, 0.45, y)) * (1.0 - smoothstep(0.42, 1.0, y));
		float lick = vfx_noise(vec2(v_p.x * 5.0 + v_info.z * 90.0, y * 6.0 - v_info.y * 9.0));
		i = (1.0 - smoothstep(w * 0.15, w, abs(v_p.x) + lick * 0.16)) * (1.0 - smoothstep(0.25, 1.0, y + lick * 0.35)) * fade * 1.5;
	} else {                          // 3 nucleo pieno
		i = (1.0 - smoothstep(0.72, 1.0, r)) * fade * fade;
	}
	vec3 c = mix(v_color.rgb, vec3(1.0, 0.97, 0.9), clamp(i * 1.2 - 0.35, 0.0, 1.0));
	COLOR = vec4(c * i * hdr_gain, v_color.a);
}

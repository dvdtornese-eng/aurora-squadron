shader_type canvas_item;
// Detriti: schegge di lamiera che ruotano su sé stesse. Forma, ammaccature e riflessi nascono dal seme.
render_mode unshaded, blend_mix, skip_vertex_transform;
#include "field.gdshaderinc"

uniform vec3 sun_color = vec3(1.25, 1.15, 1.0);
uniform vec3 ambient_color = vec3(0.32, 0.38, 0.46);
varying flat vec4 v_color;
varying flat vec4 v_info;   // seme, luce, bordo rovente, trasparenza
varying vec2 v_p;

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // dimensione, giri al secondo, attrito, seme
	float spin = p.age * d.y * 6.2832 + d.w * 50.0;
	float tumble = cos(spin * 1.37 + d.w * 20.0);
	// Vista dall'alto: il pezzo sale verso la camera e poi ricade, quindi cresce e si rimpicciolisce.
	float height = 1.0 + 0.55 * sin(min(p.t * 1.25, 1.0) * 3.1416) - 0.45 * p.t;
	float size = p.alive ? d.x * height : 0.0;
	vec2 q = VERTEX * vec2(size, size * mix(0.18, 1.0, abs(tumble)));
	VERTEX = vfx_to_layer(p.origin + vfx_drag(p.velocity, p.age, d.z) + vfx_rotate(q, spin));
	v_p = UV * 2.0 - 1.0;
	v_info = vec4(d.w, 0.35 + 0.95 * pow(max(tumble * 0.5 + 0.5, 0.0), 3.0), 1.0 - smoothstep(0.05, 0.55, p.t), 1.0 - smoothstep(0.82, 1.0, p.t));
	v_color = COLOR;
}

void fragment() {
	float s = v_info.x * 97.0;
	float dist = -1.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float a = (fi + 0.75 * vfx_hash(vec2(s, fi))) * 1.2566;
		dist = max(dist, dot(v_p, vec2(cos(a), sin(a))) - (0.34 + 0.52 * vfx_hash(vec2(fi, s + 3.0))));
	}
	float a = 1.0 - smoothstep(-0.05, 0.03, dist);
	float panel = 0.86 + 0.14 * step(0.5, fract(v_p.x * 1.7 + v_info.x * 9.0));
	vec3 metal = v_color.rgb * panel * (ambient_color * 1.2 + sun_color * v_info.y);
	float soot = vfx_noise(v_p * 3.0 + s);
	metal *= mix(0.45, 1.0, soot);
	// Rovente a chiazze, mai lungo il contorno: un bordo acceso sembrerebbe disegnato.
	float glow = smoothstep(0.38, 0.95, soot) * (1.0 - smoothstep(-0.25, 0.0, dist)) * v_info.z * v_color.a;
	COLOR = vec4(metal + vfx_fire(glow * 0.5), a * v_info.w);
}

shader_type canvas_item;
// Fuoco, fumo, polvere e acqua: flipbook volumetrici illuminati in tempo reale.
// Alfa premoltiplicato: nello stesso disegno il fuoco si somma allo sfondo e il fumo lo copre.
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;
#include "field.gdshaderinc"

const float GRID = 6.0;
const float FRAMES = 36.0;
const float MOTION_RANGE = 0.10;

uniform sampler2DArray book_light : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray book_motion : filter_linear, repeat_disable;
uniform vec3 sun_color = vec3(1.25, 1.15, 1.0);
uniform vec3 ambient_color = vec3(0.32, 0.38, 0.46);
uniform float heat_gain = 1.15;
uniform float hdr_gain = 1.0;
uniform bool blend_frames = true;   // falso in qualità bassa: metà delle letture di texture
// Ottagono occupato da ogni (strato, fotogramma): vedi VfxFlipbookBounds. Il vuoto attorno alla nube non si disegna.
uniform vec4 frame_bounds[432];

varying flat vec4 v_tint;           // rgb = colore del fumo, a = intensità del fuoco
varying flat vec4 v_cell;           // angolo dei due fotogrammi da fondere
varying flat vec3 v_mix;            // fusione, strato, opacità
varying vec2 v_uv;

vec2 cell(float f) {
	return vec2(mod(f, GRID), floor(f / GRID)) / GRID;
}

void vertex() {
	Particle p = vfx_particle(MODEL_MATRIX);
	vec4 d = INSTANCE_CUSTOM; // raggio iniziale, raggio finale, rotazione (+10 = specchiato), strato + opacità/2
	float grow = 1.0 - exp(-3.2 * p.t);
	float radius = p.alive ? mix(d.x, d.y, grow) : 0.0;
	bool mirrored = d.z > 5.0;
	float angle = mirrored ? d.z - 10.0 : d.z;
	float f = clamp(p.t, 0.0, 1.0) * (FRAMES - 1.0);
	float f0 = floor(f);
	float layer = floor(d.w + 0.001);
	int at = (int(layer) * int(FRAMES) + int(f0)) * 2;
	vec4 r = frame_bounds[at];      // xmin, ymin, xmax, ymax
	vec4 s = frame_bounds[at + 1];  // min e max di x+y e di x−y
	vec2 corners[8] = { vec2(s.x - r.y, r.y), vec2(s.w + r.y, r.y), vec2(r.z, r.z - s.w), vec2(r.z, s.y - r.z),
			vec2(s.y - r.w, r.w), vec2(s.z + r.w, r.w), vec2(r.x, r.x - s.z), vec2(r.x, s.x - r.x) };
	v_uv = corners[int(UV.x)];      // UV.x del poligono = numero del vertice
	// Il sole dei flipbook è sulla diagonale: scambiare gli assi dà una seconda forma con la stessa luce.
	vec2 local = (mirrored ? v_uv.yx : v_uv) * 2.0 - 1.0;
	VERTEX = vfx_to_layer(p.origin + vfx_drag(p.velocity, p.age, 2.2) + vfx_rotate(local, angle) * radius);
	v_cell = vec4(cell(f0), cell(min(f0 + 1.0, FRAMES - 1.0)));
	v_mix = vec3(f - f0, layer, clamp((d.w - layer) * 2.0, 0.0, 1.0));
	v_tint = COLOR;
}

void fragment() {
	vec2 uv = clamp(v_uv, 0.004, 0.996);
	float k = v_mix.x;
	vec2 uv0 = uv;
	vec2 uv1 = uv;
	vec4 s;
	if (blend_frames) {
		vec2 mv = (texture(book_motion, vec3(v_cell.xy + uv / GRID, v_mix.y)).rg - 0.5) * 2.0 * MOTION_RANGE;
		uv0 = clamp(uv - mv * k, 0.004, 0.996);
		uv1 = clamp(uv + mv * (1.0 - k), 0.004, 0.996);
		s = mix(texture(book_light, vec3(v_cell.xy + uv0 / GRID, v_mix.y)),
				texture(book_light, vec3(v_cell.zw + uv1 / GRID, v_mix.y)), k);
	} else {
		s = texture(book_light, vec3(v_cell.xy + uv / GRID, v_mix.y));
	}
	// Dove non c'è gas la compressione può lasciare valori sporchi: lì il fuoco non esiste.
	float heat = s.g * s.g * 2.2 * v_tint.a * heat_gain * smoothstep(0.02, 0.16, s.a);
	vec3 smoke = v_tint.rgb * (sun_color * s.r * 2.0 + ambient_color * s.b * 1.3);
	float a = s.a * v_mix.z;
	// Fumo, polvere e acqua non hanno fuoco: si salta il calcolo del colore incandescente.
	vec3 fire = heat > 0.0 ? vfx_fire(heat) * hdr_gain * smoothstep(0.0, 0.25, v_mix.z) : vec3(0.0);
	COLOR = vec4(fire + smoke * a, a);
}

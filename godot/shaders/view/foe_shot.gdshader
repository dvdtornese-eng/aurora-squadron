shader_type canvas_item;
// I colpi nemici, tutti in una chiamata: il corpo 3D dal foglio (strumenti/arte/colpi.py), l'alone della sua tinta che batte, e i suoi
// modi: svanito (un'ombra con un cerchio, innocuo), che sta per tornare (lampeggia), mina che sta per spaccarsi (si accende).
render_mode unshaded, blend_premul_alpha, skip_vertex_transform;

uniform sampler2D atlas : filter_linear_mipmap;
uniform float now = 0.0;
uniform vec3 glow[11];
varying flat vec4 v_info;   // riga, fotogramma, stato (0 pieno, 1 svanito, 2 torna, 3 si spacca), seme
varying vec2 v_p;

const float MARGIN = 1.45;   // il rettangolo è più largo del disegno: fa posto all'alone

void vertex() {
	VERTEX = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_p = UV - 0.5;
	v_info = INSTANCE_CUSTOM;
}

void fragment() {
	int row = int(v_info.x + 0.5);
	vec3 tint = glow[row];
	vec2 cell = v_p * MARGIN + 0.5;
	float inside = step(abs(cell.x - 0.5), 0.5) * step(abs(cell.y - 0.5), 0.5);
	vec2 at = (clamp(cell, 0.0, 1.0) + vec2(floor(v_info.y + 0.5), float(row))) / vec2(8.0, 11.0);
	// le derivate vengono dalle coordinate non tagliate: così il mipmap non salta sul bordo
	vec2 smooth_at = v_p * MARGIN / vec2(8.0, 11.0);
	vec4 tex = textureGrad(atlas, at, dFdx(smooth_at), dFdy(smooth_at)) * inside;
	float d = length(v_p) * 2.0;
	float pulse = 0.8 + 0.2 * sin(now * 13.0 + v_info.w);
	float halo = pow(max(1.0 - d, 0.0), 1.4) * 1.25 * pulse;
	vec3 rgb = tex.rgb * tex.a + tint * halo * (1.0 - tex.a * 0.8);
	float a = tex.a + halo * 0.42 * (1.0 - tex.a);
	int state = int(v_info.z + 0.5);
	if (state == 1 || state == 2) {
		float shown = state == 1 ? 0.16 : (fract(now * 14.0) < 0.5 ? 0.75 : 0.25);
		float ring = (1.0 - smoothstep(0.02, 0.05, abs(d - 0.56))) * 0.55;
		rgb = rgb * shown + mix(tint, vec3(1.0), 0.35) * ring;
		a = a * shown + ring * 0.6;
	} else if (state == 3) {
		float flash = step(0.5, fract(now * 9.0));
		float warn = pow(max(1.0 - d, 0.0), 0.8) * flash;
		rgb += mix(tint, vec3(1.0), 0.5) * warn * 0.8;
		a = min(1.0, a + warn * 0.4);
	}
	COLOR = vec4(rgb, a);
}

shader_type canvas_item;
// Il raggio del SOLAR LASER e, con `column`, la colonna di luce della mossa `lance`. Si disegna su un rettangolo che va dalla punta (UV.y 0)
// al muso (UV.y 1). Alfa premoltiplicato: il cuore copre lo sfondo (si legge anche sul mare chiaro), l'alone si somma.
render_mode unshaded, blend_premul_alpha;

uniform vec3 core_color : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 edge_color : source_color = vec3(1.0, 0.31, 0.43);
uniform vec2 size = vec2(36.0, 300.0);     // misure del rettangolo in unità del campo
uniform float time = 0.0;                  // orologio della partita: in pausa il raggio si ferma
uniform float power = 1.0;                 // accensione e spegnimento
uniform bool column = false;
uniform float detail = 1.0;                // 0 in qualità bassa

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;                  // -1..1 di traverso
	float up = (1.0 - UV.y) * size.y;              // unità percorse dal muso
	float down = UV.y * size.y;                    // unità dalla punta
	float d = abs(x);
	// Il raggio nasce stretto al muso e si apre in pochi punti; in cima sfuma.
	float open = smoothstep(0.0, column ? 46.0 : 22.0, up);
	float tip = smoothstep(0.0, 10.0, down);
	float wave = sin(up * 0.21 - time * 34.0) * 0.5 + 0.5;
	vec3 color = vec3(0.0);
	float alpha = 0.0;
	if (!column) {
		float grain = detail > 0.5 ? noise(vec2(x * 5.0, up * 0.07 - time * 17.0)) : 0.5;
		float width = mix(0.35, 1.0, open) * (0.90 + 0.10 * wave + 0.12 * (grain - 0.5));
		float r = d / width;
		float core = 1.0 - smoothstep(0.17, 0.27, r);
		float sheath = 1.0 - smoothstep(0.24, 0.52, r);
		float glow = exp(-r * r * 5.5);
		// Onde chiare che salgono lungo il raggio.
		float beads = pow(wave, 6.0) * sheath;
		float strands = 0.0;
		if (detail > 0.5) {
			float a = sin(up * 0.075 - time * 21.0) * 0.55;
			float b = sin(up * 0.11 - time * 29.0 + 2.6) * 0.48;
			strands = (1.0 - smoothstep(0.02, 0.09, abs(x - a))) + (1.0 - smoothstep(0.02, 0.09, abs(x - b)));
			strands = min(strands, 1.0) * open;
		}
		color = edge_color * (sheath * 0.95 + glow * 0.55) + core_color * (core + beads * 0.55) + mix(edge_color, core_color, 0.55) * strands * 0.75;
		alpha = clamp(sheath * 0.92 + glow * 0.22 + strands * 0.45, 0.0, 1.0);
		color = mix(color, core_color, core * 0.9);
		color += edge_color * exp(-up * 0.035) * glow * 0.9;          // bocca del raggio
	} else {
		float width = mix(0.22, 1.0, sqrt(open));
		float r = d / (0.80 * width);                               // 1 = bordo della colonna (LANCE_HALF)
		float inside = 1.0 - smoothstep(0.94, 1.04, r);
		// Un cilindro di luce tenue con dentro due lance piene: il terreno si intravede fra l'una e l'altra.
		float round_face = sqrt(max(0.0, 1.0 - r * r));
		float wall = inside * (0.07 + 0.34 * pow(clamp(r, 0.0, 1.0), 5.0));
		float rail = exp(-pow(abs(r - 0.97) * 17.0, 2.0));
		float turn = fract((up - time * 260.0 + round_face * 34.0) / 128.0);
		float hoop = inside * exp(-pow((turn - 0.5) * 17.0, 2.0)) * (0.10 + 0.55 * r * r);
		float grain = detail > 0.5 ? noise(vec2(floor(x * 2.0) * 7.0, up * 0.03 - time * 11.0)) : 0.5;
		float lance = abs(r - 0.40) * (0.90 + 0.22 * (grain - 0.5) - 0.10 * wave);
		float pulse = sin(up * 0.085 - time * 27.0 + step(0.0, x) * 2.1) * 0.5 + 0.5;    // gli sbuffi delle due lance non vanno insieme
		float core = (1.0 - smoothstep(0.02 + 0.03 * pulse, 0.085 + 0.045 * pulse, lance)) * open;
		float glow = exp(-lance * lance * (52.0 - 22.0 * pulse)) * open;
		float streaks = detail > 0.5 ? noise(vec2(x * 19.0, up * 0.011 - time * 6.5)) : 0.5;
		streaks = smoothstep(0.58, 0.95, streaks) * inside;
		float halo = exp(-max(r - 1.0, 0.0) * 9.0) * (1.0 - inside) * 0.45;
		color = edge_color * (wall + rail * 0.7 + halo + streaks * 0.40 + glow * 0.90) + mix(edge_color, core_color, 0.6) * hoop * 0.75
				+ core_color * (core + rail * 0.22 + streaks * 0.16 + glow * pow(wave, 5.0) * 0.45);
		alpha = clamp(wall * 0.70 + rail * 0.50 + hoop * 0.32 + glow * 0.45 + core * 0.80 + halo * 0.22, 0.0, 0.93);
		color = mix(color, core_color, core * (0.62 + 0.30 * pulse));
		color += core_color * exp(-up * 0.030) * inside * 0.55;
		alpha = clamp(alpha + exp(-up * 0.030) * inside * 0.3, 0.0, 0.95);
	}
	float fade = tip * power;
	COLOR = vec4(color * fade, alpha * fade);
}

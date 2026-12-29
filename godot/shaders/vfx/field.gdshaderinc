// Base comune dei "campi" VFX: particelle senza stato, calcolate tutte nella scheda grafica.
//
// Ogni istanza del MultiMesh è una particella. Posizione, età e dimensione si ricavano da come è nata, quindi
// la CPU scrive l'istanza una volta sola e poi non la tocca più. La Transform2D dell'istanza NON è una
// trasformazione: trasporta i dati a 32 bit che non possono perdere precisione.
//   asse X = velocità iniziale   asse Y = (istante di nascita, durata)   origine = posizione iniziale
// COLOR e INSTANCE_CUSTOM (16 bit in Compatibility) portano tinta e parametri del singolo campo.

uniform float now = 0.0;            // orologio del sistema VFX: rallenta con l'hit-stop, si ferma in pausa
uniform vec4 layer_basis = vec4(1.0, 0.0, 0.0, 1.0); // livello del gioco a cui appartiene il campo
uniform vec2 layer_origin = vec2(0.0);
uniform vec2 drift = vec2(0.0);      // quanto il mondo è scorso sotto una camera ferma (vedi Vfx.set_world_motion)

struct Particle {
	vec2 origin;
	vec2 velocity;
	float age;     // secondi
	float t;       // età normalizzata 0..1
	bool alive;
};

Particle vfx_particle(mat4 model) {
	mat2 inv = inverse(mat2(layer_basis.xy, layer_basis.zw));
	vec2 timing = inv * model[1].xy;
	Particle p;
	p.velocity = inv * model[0].xy;
	p.origin = inv * (model[3].xy - layer_origin) + drift;
	p.age = now - timing.x;
	p.t = p.age / max(timing.y, 0.0001);
	p.alive = p.age >= 0.0 && p.t < 1.0;
	return p;
}

// Spostamento con attrito esponenziale: soluzione esatta, uguale a ogni frequenza di fotogrammi.
vec2 vfx_drag(vec2 velocity, float age, float drag) {
	return velocity * (1.0 - exp(-drag * age)) / max(drag, 0.0001);
}

vec2 vfx_to_layer(vec2 p) {
	return mat2(layer_basis.xy, layer_basis.zw) * p + layer_origin;
}

vec2 vfx_rotate(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float vfx_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vfx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(vfx_hash(i), vfx_hash(i + vec2(1.0, 0.0)), f.x),
			mix(vfx_hash(i + vec2(0.0, 1.0)), vfx_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float vfx_fbm(vec2 p) {
	return vfx_noise(p) * 0.55 + vfx_noise(p * 2.13 + 7.1) * 0.29 + vfx_noise(p * 4.31 + 3.7) * 0.16;
}

// Colore di un gas incandescente: nero, rosso cupo, arancio, giallo, bianco caldo.
vec3 vfx_fire(float h) {
	vec3 c = mix(vec3(0.0), vec3(0.42, 0.045, 0.008), smoothstep(0.02, 0.16, h));
	c = mix(c, vec3(0.98, 0.26, 0.035), smoothstep(0.12, 0.36, h));
	c = mix(c, vec3(1.12, 0.60, 0.13), smoothstep(0.32, 0.62, h));
	c = mix(c, vec3(1.22, 0.96, 0.46), smoothstep(0.55, 0.95, h));
	return mix(c, vec3(1.35, 1.28, 1.05), smoothstep(0.90, 1.55, h));
}

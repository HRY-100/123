// Hasards et bruits communs aux décors de l'accueil (maquette « Douze interfaces »).

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * 2.3283064e-10;
}

#ifdef BRUIT_IMAGE   // lu dans une image de 256 × 256 : plus rapide pour ce qui se redessine à chaque image
uniform sampler2D tN : filter_linear, repeat_enable;

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(tN, (i + f + 0.5) / 256.0, 0.0).r;
}
#else
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0)), f.x), f.y);
}
#endif

// Bruit par octaves ; tourne et grossit à chaque octave.
float fb(vec2 p, int o) {
	float a = 0.5;
	float s = 0.0;
	float t = 0.0;
	for (int i = 0; i < o; i++) {
		s += a * vn(p);
		t += a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 17.3;
		a *= 0.5;
	}
	return s / t;
}

// Tramage : casse les paliers des dégradés sombres.
float ign(vec2 c) { return fract(52.9829189 * fract(dot(c, vec2(0.06711056, 0.00583715)))); }

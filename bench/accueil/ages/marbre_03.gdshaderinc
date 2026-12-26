// Bruit et marbre veiné de l'Âge III. Le bruit se lit dans une image : bien moins cher qu'un calcul.
uniform sampler2D tN : filter_linear, repeat_enable;

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(tN, (i + f + 0.5) / 256.0, 0.0).r;
}

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * 2.3283064e-10;
}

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

float ign(vec2 c) { return fract(52.9829189 * fract(dot(c, vec2(0.06711056, 0.00583715)))); }

vec3 marbre(vec2 u, float s) {
	vec2 w = vec2(fb(u * 0.8 + s, 4), fb(u * 0.8 + s + 9.0, 4));
	float v = abs(fb(u * 0.95 + w * 2.6 + s * 3.0, 5) * 2.0 - 1.0);
	float v2 = abs(fb(u * 2.7 + w * 3.4 + s, 4) * 2.0 - 1.0);
	vec3 c = mix(vec3(0.82, 0.79, 0.735), vec3(0.71, 0.69, 0.655), w.x * 1.2);
	c = mix(c, vec3(0.44, 0.435, 0.44), smoothstep(0.085, 0.0, v) * 0.55);
	return mix(c, vec3(0.60, 0.50, 0.38), smoothstep(0.05, 0.0, v2) * 0.28);
}

vec3 ton(vec3 k) {
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	return pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
}

shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge IV : une ville fortifiée une nuit d'orage, lune derrière les nuées, pluie, bannières, éclairs.

#define HC 30.0
#define ZN 24.0
#define ZF 16000.0
#define KE vec3(0.1208, 0.2415, 9.0212)
#define VENT 5.0
#define EXPO 1.55
#define EAUL 0.010
#define EAUE 0.5
#define EAUA 0.13
#define EAUC vec3(0.008, 0.011, 0.014)
#include "paysage.gdshaderinc"

uniform vec2 FO = vec2(0.0);       // éclair : force, place

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec2 w = vec2(e.x * 0.85, F * 0.30) / (y + 0.16) + vec2(T * 0.040, T * 0.012);
	float c = nue(w * 1.05, 6);
	float l = nue(w * 1.05 + vec2(0.12, -0.06), 5);
	float d = smoothstep(0.30, 0.72, c);
	float r = clamp(0.5 + (c - l) * 5.0, 0.0, 1.3);
	vec2 lune = e - vec2(0.62, -0.62);
	vec3 lu = vec3(0.55, 0.68, 1.0) * (0.10 + 1.25 * exp(-length(lune * vec2(1.0, 1.2)) * 2.3));
	vec3 k = vec3(0.030, 0.040, 0.066) + lu * 0.42 * (1.0 - d);
	k = mix(k, vec3(0.018, 0.022, 0.034) + lu * (0.10 + 0.62 * r) * smoothstep(1.0, 0.35, d), d * 0.95);
	float m = length(lune);
	k += vec3(0.85, 0.92, 1.0) * (smoothstep(0.052, 0.046, m) * 2.2 + 0.10 * exp(-m * 9.0)) * pow(1.0 - d, 1.5);
	k += vec3(0.10, 0.12, 0.16) * exp(-y * 9.0) * 0.7;
	return k + vec3(0.62, 0.72, 1.0) * FO.x * (0.16 + 1.3 * r * r * d * exp(-abs(e.x - FO.y) * 1.3)) * smoothstep(1.3, 0.0, y);
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	a *= mix(1.5, 0.18, smoothstep(0.34, 0.60, fb(W.xz * 0.0036 + vec2(T * 0.034, T * 0.008), 4)));
	b *= 0.62;
	b += b * vec3(3.2, 3.9, 5.6) * FO.x * 1.5;
	vec2 z = floor(uvP(e) * vec2(480.0, 254.0) / 3.0);
	c *= (0.80 + 0.34 * vn(vec2(T * 3.0 + h2(z) * 50.0, h2(z) * 9.0))) * 0.62;
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = vec3(0.052, 0.066, 0.094) + vec3(0.30, 0.36, 0.50) * FO.x * 0.8;
	k = mix(k, c * a, 1.0 - exp(-Z * 0.00052));
	float n = fb(vec2(W.x * 0.010 - T * 0.05, W.y * 0.06 + W.z * 0.004 + T * 0.01), 5);
	return mix(k, (c * 1.7 + vec3(0.010, 0.012, 0.016)) * a, smoothstep(0.40, 0.74, n) * smoothstep(30.0, 1.0, W.y) * smoothstep(110.0, 330.0, Z) * 0.62);
}

float eclair(vec2 e, float g) {
	float x = FO.y;
	float y = -e.y;
	if (y < -0.02 || y > 1.5) { return 0.0; }
	float z = x + 0.16 * (vn(vec2(y * 7.0, g)) - 0.5) + 0.055 * (vn(vec2(y * 27.0, g + 5.0)) - 0.5) + 0.02 * (vn(vec2(y * 80.0, g + 9.0)) - 0.5);
	float d = abs(e.x - z);
	float r = smoothstep(0.0050, 0.0008, d) * 3.0 + 0.10 * exp(-d * 38.0);
	for (float i = 0.0; i < 3.0; i++) {
		float y0 = 0.25 + 0.2 * i;
		if (y < y0) {
			float b = x + 0.16 * (vn(vec2(y0 * 7.0, g)) - 0.5) + (h1(i + g) < 0.5 ? -1.0 : 1.0) * (y0 - y) * (0.5 + h1(i + g + 3.0)) + 0.06 * (vn(vec2(y * 31.0, g + i)) - 0.5);
			r += smoothstep(0.003, 0.0005, abs(e.x - b)) * 1.5 * smoothstep(y0 - 0.24, y0 - 0.10, y);
		}
	}
	return r;
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	if (FO.x > 0.02 && Zp > 900.0) { k += vec3(0.75, 0.84, 1.0) * eclair(e, floor(FO.y * 97.0)) * FO.x * 1.6 * smoothstep(1.45, 0.75, -e.y); }
	const vec3 FUMEES[5] = { vec3(28.0, 24.0, 128.0), vec3(8.0, 14.0, 108.0), vec3(52.0, 15.0, 150.0), vec3(-20.0, 68.0, 292.0), vec3(30.0, 15.0, 92.0) };
	for (int i = 0; i < 5; i++) {
		if (Zp < FUMEES[i].z - 8.0) { continue; }
		vec2 b = sur(FUMEES[i]);
		vec2 f = panache(vec2(e.x - b.x, b.y - e.y), 0.22, 0.006, 0.62, 1.3, float(i) + 2.0);
		k = mix(k, (vec3(0.045, 0.053, 0.074) + vec3(0.065, 0.078, 0.11) * f.y) * (1.0 + 3.0 * FO.x), f.x * 0.42);
	}
	const vec3 TOURS[4] = { vec3(8.5, 99.0, 304.0), vec3(-46.0, 86.5, 280.0), vec3(4.0, 86.5, 255.0), vec3(56.0, 86.5, 284.0) };
	for (int i = 0; i < 4; i++) {   // bannières
		vec2 v = (e - sur(TOURS[i])) / (F / TOURS[i].z) * vec2(-1.0, 1.0);
		float u = v.x / (i == 0 ? 9.0 : 6.5);
		float o = v.x * 1.1 - T * 7.0 + float(i);
		if (u > 0.0 && u < 1.0) { k = mix(k, vec3(0.20, 0.018, 0.016) * (0.16 + 0.35 * (0.55 + 0.45 * cos(o))) * (1.0 + 5.0 * FO.x), smoothstep(0.35, -0.35, abs(v.y - 0.9 * sin(o) * u - 0.4) - (1.35 - 0.55 * u))); }
	}
	float b = 0.0;
	for (float i = 0.0; i < 9.0; i++) {   // corbeaux
		float a = T * (0.22 + 0.05 * h1(i)) + i * 0.9;
		vec2 c = vec2(0.02 + cos(a) * (0.20 + 0.09 * h1(i + 2.0)), -0.40 + sin(a) * 0.055 + 0.05 * (h1(i + 5.0) - 0.5));
		vec2 v = (e - c) / (0.0095 * (1.0 + 0.25 * sin(a)));
		if (abs(v.x) < 1.1 && abs(v.y) < 1.1) { b = max(b, oiseau(v, T * 7.0 + i * 2.0)); }
	}
	k = mix(k, vec3(0.006, 0.007, 0.010), b * 0.9);
	float r = 0.0;
	for (int i = 0; i < 3; i++) {   // pluie
		float z = 8.0 + float(i) * 7.0;
		vec2 g = vec2(e.x * z * 2.1 + e.y * z * 0.42, e.y * z * 0.16 - T * (3.6 + float(i) * 0.7));
		vec2 c = floor(g);
		vec2 f = fract(g);
		float h = h2(c + float(i) * 37.0);
		r += step(0.55, h) * smoothstep(0.09, 0.0, abs(f.x - 0.5 - 0.3 * (h2(c + 9.0) - 0.5))) * smoothstep(0.0, 0.3, f.y) * smoothstep(1.0, 0.6, f.y) * (0.75 - 0.2 * float(i));
	}
	return k + vec3(0.42, 0.50, 0.64) * r * (0.050 + 0.42 * FO.x);
}

#include "paysage_corps.gdshaderinc"

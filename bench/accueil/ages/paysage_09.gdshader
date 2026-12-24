shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge IX : métropole de nuit au bord de l'eau, fenêtres, files de voitures, drones et avions.

#define HC 88.0
#define ZN 50.0
#define ZF 16000.0
#define KE vec3(0.0205, 0.0727, 15.2439)
#define VENT 0.0
#define EXPO 1.75
#define EAUL 0.0032
#define EAUE 0.12
#define EAUA 0.17
#define EAUC vec3(0.004, 0.007, 0.014)
#include "paysage.gdshaderinc"

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec2 w = vec2(e.x * 0.8, F * 0.24) / (y + 0.16) + vec2(T * 0.016, T * 0.002);
	float n = nue(w * 1.1, 6);
	float d = smoothstep(0.36, 0.72, n);
	float l = clamp(0.5 + (n - nue(w * 1.1 + vec2(0.03, 0.12), 5)) * 4.0, 0.0, 1.2);
	float g = exp(-y * 2.6);
	vec3 k = mix(vec3(0.085, 0.060, 0.075), vec3(0.006, 0.010, 0.024), smoothstep(0.0, 0.8, y));
	k += vec3(0.7, 0.85, 1.0) * etoiles(e, 40.0) * 0.45 * (1.0 - d) * smoothstep(0.2, 0.7, y);
	return mix(k, vec3(0.24, 0.145, 0.13) * g * (0.35 + l) + vec3(0.010, 0.013, 0.024), d * 0.85);
}

// Les fenêtres s'allument et s'éteignent une à une ; les feux rouges des tours clignotent.
void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	a *= 1.2;
	b *= 0.8;
	float h = h2(floor(uvP(e) * vec2(520.0, 275.0)) + 3.0);
	float on = mix(1.0, step(0.5, fract(h * 7.0 + T * (0.010 + 0.03 * h))), step(0.80, h));
	c *= mix(0.7, 1.0, on) * 0.34;
	float r = smoothstep(0.60, 0.90, c.r / (c.r + c.g + c.b + 0.001));
	c *= mix(1.0, 0.2 + 2.4 * pow(0.5 + 0.5 * sin(T * 2.4 + h * 6.0), 8.0), r);
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = vec3(0.105, 0.070, 0.082);
	k = mix(k, c * a, 1.0 - exp(-Z * 0.00024));
	float n = fb(vec2(W.x * 0.0022 - T * 0.010, W.y * 0.010), 4);
	return mix(k, c * 1.3 * a, smoothstep(0.45, 0.75, n) * smoothstep(60.0, 240.0, W.y) * smoothstep(500.0, 1500.0, Z) * 0.40);
}

// Files de voitures, posées sur la chaussée dans le repère des rues.
vec3 files(vec2 e, float Zp) {
	if (e.y < 0.045) { return vec3(0.0); }
	float Zs = (HC - 2.6) * F / e.y;
	if (Zp < Zs - 14.0) { return vec3(0.0); }
	vec2 g = ro(0.10) * vec2(e.x * Zs / F, Zs);
	vec3 k = vec3(0.0);
	float m = mod(g.x + 52.0, 104.0) - 52.0;
	if (abs(m) < 9.5 && g.y > 330.0) {
		float av = floor((g.x + 52.0) / 104.0);
		float vo = floor(m / 3.1);
		float se = m < 0.0 ? 1.0 : -1.0;
		float u = g.y + se * T * (13.0 + 4.0 * h1(vo + av * 5.0));
		float pf = 1.0 + Zs * 0.004;
		float d = smoothstep(0.11 * pf, 0.02, abs(fract(u / 19.0) - 0.5)) * smoothstep(1.5 * pf, 0.2, abs(m - (vo + 0.5) * 3.1));
		k += step(0.36, h2(vec2(floor(u / 19.0), vo + av * 11.0))) * d * (se > 0.0 ? vec3(2.0, 1.80, 1.44) : vec3(1.1, 0.11, 0.055));
	}
	float my = mod(g.y + 52.0, 104.0) - 52.0;
	if (abs(my) < 9.5 && g.y > 380.0 && abs(m) > 9.0) {
		float vo = floor(my / 3.1);
		float se = my < 0.0 ? 1.0 : -1.0;
		float u = g.x + se * T * (12.0 + 3.0 * h1(vo + 7.0));
		k += step(0.5, h2(vec2(floor(u / 21.0), vo + floor(g.y / 104.0) * 13.0))) * smoothstep(0.10, 0.02, abs(fract(u / 21.0) - 0.5)) * smoothstep(1.6, 0.3, abs(my - (vo + 0.5) * 3.1)) * (se > 0.0 ? vec3(0.9, 0.79, 0.63) : vec3(0.9, 0.09, 0.045));
	}
	return k * smoothstep(3200.0, 700.0, Zs);
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	if (eau < 0.5) { k += files(e, Zp) * 0.55; }
	for (int i = 0; i < 3; i++) {   // couloirs de drones
		float a = float(i);
		float y = -0.10 - 0.13 * a - 0.02 * sin(e.x * 2.0 + a);
		float u = (e.x - T * (i == 1 ? -1.0 : 1.0) * (0.030 + 0.010 * a)) * 9.0 + a * 3.0;
		float c = floor(u);
		vec2 d = vec2((fract(u) - 0.5) / 9.0, e.y - y - 0.012 * sin(c * 3.0 + T * 0.4));
		vec2 r = d - vec2(0.005, 0.0);
		k += step(0.42, h1(c + a * 31.0)) * (vec3(0.75, 0.90, 1.0) * exp(-dot(d, d) * 90000.0) + vec3(1.0, 0.12, 0.06) * step(0.86, fract(T * 0.8 + h1(c) * 5.0)) * exp(-dot(r, r) * 70000.0) * 1.6);
	}
	vec2 d = e - vec2(1.8 - mod(T * 0.022, 3.8), -0.50 + 0.02 * mod(T * 0.022, 3.8));   // un avion
	vec2 g = d - vec2(0.012, 0.0);
	vec2 v = d + vec2(0.012, 0.0);
	k += vec3(1.0, 0.95, 0.9) * (0.9 * exp(-dot(d, d) * 42000.0) + step(0.90, fract(T * 0.9)) * 2.2 * exp(-dot(d, d) * 16000.0)) + vec3(1.0, 0.1, 0.05) * exp(-dot(g, g) * 60000.0) + vec3(0.1, 1.0, 0.3) * exp(-dot(v, v) * 60000.0);
	if (EV.z < 5.0) {   // un clic : une onde parcourt la ville
		float Zs = EV.y > 0.03 ? HC * F / EV.y : 900.0;
		float zz = min(Zp, 4000.0);
		float o = distance(vec2(e.x * zz / F, zz), vec2(EV.x * Zs / F, Zs)) - EV.z * 420.0;
		k += k * vec3(1.6, 3.2, 5.0) * exp(-o * o * 0.0006) * exp(-EV.z * 0.6) + vec3(0.010, 0.034, 0.060) * exp(-o * o * 0.0010) * exp(-EV.z * 0.6) * step(Zp, 1e5);
	}
	return k;
}

#include "paysage_corps.gdshaderinc"

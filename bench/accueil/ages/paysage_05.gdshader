shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge V : un port au crépuscule, galions qui rentrent, barques à lanterne, phare, comète.

#define HC 21.0
#define ZN 60.0
#define ZF 14000.0
#define KE vec3(0.3864, 0.3833, 5.3965)
#define VENT 1.0
#define EXPO 1.30
#define EAUL 0.0045
#define EAUE 0.17
#define EAUA 0.16
#define EAUC vec3(0.012, 0.018, 0.036)
#define SOLX -1.0
#define SOLW 0.7
#define SOLC vec3(1.0, 0.48, 0.24)
#define SOLI 1.1
#define REFLET
#include "paysage.gdshaderinc"

vec3 galion(int i) {
	return i == 0 ? vec3(150.0 - mod(T * 1.9 + 95.0, 330.0), 0.14 * sin(T * 0.7), 132.0) : vec3(mod(T * 1.5 + 60.0, 460.0) - 240.0, 0.12 * sin(T * 0.6 + 1.0), 176.0);
}

vec3 reflet(vec3 k, vec2 r) {
	for (int i = 1; i >= 0; i--) {
		vec3 P = galion(i);
		vec2 c = sur(P);
		float s = F / P.z;
		vec4 m = lut(vec2((r.x - c.x) / (50.0 * s) + (i == 0 ? 0.45 : 0.55), (c.y - r.y) / (39.06 * s) + 0.915), vec2(3.0, 1.0), i == 0 ? 2.0 : 0.0, 2.3, 2.0);
		k = k * (1.0 - m.a) + m.rgb * 0.8;
	}
	return k;
}

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec3 k = mix(vec3(0.98, 0.42, 0.20), vec3(0.56, 0.30, 0.36), smoothstep(0.0, 0.20, y));
	k = mix(k, vec3(0.15, 0.17, 0.36), smoothstep(0.10, 0.50, y));
	k = mix(k, vec3(0.030, 0.050, 0.135), smoothstep(0.35, 1.2, y));
	k += vec3(1.0, 0.42, 0.14) * 0.70 * exp(-length((e - vec2(-1.5, -0.02)) * vec2(0.7, 1.9)) * 1.9);
	float nuit = smoothstep(0.10, 0.55, y);
	k += vec3(0.85, 0.92, 1.0) * (etoiles(e, 26.0) * 2.2 + etoiles(e + 5.0, 52.0) * 1.1) * nuit;
	vec2 m = e - vec2(0.52, -0.475);   // croissant de lune et lumière cendrée
	float d = length(m);
	float disque = smoothstep(0.0405, 0.0375, d);
	float cr = disque * smoothstep(-0.006, 0.010, length(m - vec2(0.017, -0.010)) - 0.036);
	k += vec3(1.0, 0.93, 0.78) * (cr * 3.2 + disque * 0.035) + vec3(0.9, 0.8, 0.7) * 0.055 * exp(-d * 14.0);
	vec2 c = e - vec2(-0.12, -0.52);   // la grande comète
	vec2 q = ro(-0.62) * c;
	float queue = smoothstep(0.0, -0.02, q.y) * exp(q.y * 3.6);
	float la = 0.004 - q.y * 0.10;
	k += vec3(0.80, 0.88, 1.0) * (exp(-dot(c, c) * 26000.0) * 2.4 + 0.16 * exp(-length(c) * 46.0) + queue * 0.34 * exp(-pow((q.x - q.y * q.y * 0.16) / la, 2.0)) * (0.8 + 0.3 * vn(vec2(q.y * 30.0 + T * 0.5, q.x * 90.0)))) * nuit;
	vec2 w = vec2(e.x * 0.9, F * 0.26) / (y + 0.10) + vec2(-T * 0.007, T * 0.001);
	float n = nue(w, 5);
	float l = clamp(0.45 - (n - nue(w + vec2(0.13, -0.05), 4)) * 5.0, 0.0, 1.3);
	return mix(k, mix(vec3(0.13, 0.11, 0.20), vec3(1.05, 0.44, 0.26), l * exp(-y * 2.2)), smoothstep(0.50, 0.74, n) * 0.80 * smoothstep(0.0, 0.08, y) * smoothstep(1.3, 0.4, y));
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	a *= vec3(1.0, 0.92, 0.90) * 1.05;
	b *= 0.82;
	vec2 z = floor(uvP(e) * vec2(480.0, 254.0) / 3.0);
	c *= (0.84 + 0.26 * vn(vec2(T * 2.4 + h2(z) * 50.0, h2(z) * 9.0))) * 0.62;
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = mix(vec3(0.30, 0.22, 0.30), vec3(0.72, 0.34, 0.22), smoothstep(0.8, -1.5, e.x));
	k = mix(k, c * a, 1.0 - exp(-Z * 0.00020));
	float n = fb(vec2(W.x * 0.008 - T * 0.02, W.y * 0.08), 4);
	return mix(k, c * 0.9 * a, smoothstep(0.45, 0.8, n) * smoothstep(26.0, 2.0, W.y) * smoothstep(150.0, 320.0, Z) * 0.30);
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	const vec3 FUMEES[4] = { vec3(-120.0, 24.0, 300.0), vec3(90.0, 26.0, 310.0), vec3(160.0, 24.0, 300.0), vec3(-30.0, 26.0, 330.0) };
	for (int i = 0; i < 4; i++) {
		vec2 b = sur(FUMEES[i]);
		vec2 f = panache(vec2(e.x - b.x, b.y - e.y), 0.17, 0.003, -0.55, 0.8, float(i) + 4.0);
		if (Zp > FUMEES[i].z - 40.0) { k = mix(k, mix(vec3(0.12, 0.10, 0.16), vec3(0.62, 0.32, 0.26), f.y), f.x * 0.42); }
	}
	vec2 phare = e - sur(vec3(222.0, 29.8, 143.0));
	k += vec3(1.0, 0.60, 0.24) * (0.8 + 0.35 * vn(vec2(T * 6.0, 3.0))) * (0.9 * exp(-dot(phare, phare) * 5200.0) + 0.13 * exp(-length(phare) * 13.0));
	for (int i = 1; i >= 0; i--) {   // galions : écume, coque et voiles, lanterne de poupe
		vec3 P = galion(i);
		if (Zp < P.z - 30.0) { continue; }
		float s = F / P.z;
		vec2 z = ro(0.018 * sin(T * 0.62 + float(i) * 2.0)) * (e - sur(P)) / s;
		float fl = i == 0 ? -1.0 : 1.0;
		float ec = smoothstep(1.2, 0.0, abs(z.y - 0.4 - 0.05 * max(0.0, -fl * z.x))) * smoothstep(-70.0, -14.0, fl * z.x) * step(fl * z.x, 19.0) * (0.3 + 0.7 * smoothstep(0.45, 0.75, fb(vec2(z.x * 0.5, z.y * 2.0 + T), 4)));
		k = mix(k, vec3(0.52, 0.40, 0.42), ec * 0.42 * eau);
		vec4 m = lut(vec2(z.x / 50.0 + (i == 0 ? 0.45 : 0.55), z.y / 39.06 + 0.915), vec2(3.0, 1.0), i == 0 ? 2.0 : 0.0, 2.3, log2(max(1.0, 512.0 / (50.0 * s * PXL))));
		k = k * (1.0 - m.a) + m.rgb;
		vec2 f = z - vec2(-fl * 18.5, -10.5);
		k += vec3(1.0, 0.55, 0.20) * exp(-dot(f, f) * 0.9) * 1.3 * (0.8 + 0.3 * vn(vec2(T * 5.0, 7.0)));
	}
	for (float i = 0.0; i < 4.0; i++) {   // lanternes des barques
		vec2 c = e - sur(vec3(-46.0 + i * 31.0 + 4.0 * sin(T * 0.06 + i), 1.7, 150.0 + i * 13.0));
		k += vec3(1.0, 0.55, 0.20) * (0.75 + 0.35 * vn(vec2(T * 5.0 + i * 9.0, 1.0))) * (1.1 * exp(-dot(c, c) * 42000.0) + 0.05 * exp(-length(c) * 40.0));
	}
	if (EV.z < 1.4) {   // un clic dehors : une étoile filante
		vec2 d = normalize(vec2(-0.8, 0.36));
		vec2 v = e - vec2(EV.x, min(EV.y, -0.25));
		float s = dot(v, d);
		float u = EV.z * 1.1;
		k += vec3(0.9, 0.95, 1.0) * smoothstep(0.0035, 0.0, abs(dot(v, vec2(-d.y, d.x)))) * smoothstep(u - 0.42, u, s) * step(s, u) * step(0.0, s) * exp(-EV.z * 1.6) * 2.6 * step(400.0, Zp);
	}
	return k;
}

#include "paysage_corps.gdshaderinc"

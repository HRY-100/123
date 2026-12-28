shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VI : la ville industrielle, ses cheminées, ses hauts fourneaux, l'express à vapeur sur le viaduc.

#define HC 27.0
#define ZN 24.0
#define ZF 12000.0
#define KE vec3(0.1917, 0.0754, 2.5172)
#define VENT 0.0
#define EXPO 1.12
#define EAUL 0.012
#define EAUE 0.5
#define EAUA 0.07
#define EAUC vec3(0.030, 0.026, 0.018)
#define SOLX -1.2
#define SOLW 0.6
#define SOLC vec3(1.0, 0.70, 0.40)
#define SOLI 0.8
#include "paysage.gdshaderinc"

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec3 k = mix(vec3(0.96, 0.70, 0.44), vec3(0.60, 0.52, 0.46), smoothstep(0.0, 0.40, y));
	k = mix(k, vec3(0.27, 0.27, 0.29), smoothstep(0.22, 1.2, y));
	float s = length(e - vec2(-0.86, -0.36));
	k += vec3(1.0, 0.62, 0.28) * (0.75 * exp(-s * 2.0) + smoothstep(0.047, 0.041, s) * 2.1);
	vec2 w = vec2(e.x * 0.8, F * 0.26) / (y + 0.17) + vec2(T * 0.018, T * 0.002);
	float n = nue(w * 1.1, 6);
	float l = clamp(0.5 - (n - nue(w * 1.1 + vec2(0.12, -0.03), 5)) * 4.6, 0.0, 1.25);
	return mix(k, mix(vec3(0.24, 0.21, 0.20), vec3(0.98, 0.74, 0.50), l * exp(-y * 0.6)), smoothstep(0.36, 0.72, n) * 0.78);
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	float o = smoothstep(0.34, 0.64, fb(W.xz * 0.0045 + vec2(T * 0.022, T * 0.004), 4));
	a *= vec3(1.05, 0.98, 0.90) * mix(2.1, 0.45, o);
	b *= 1.45;
	vec2 v = (W.xz - vec2(3.0, 264.0)) / 46.0;   // les hauts fourneaux
	c *= mix(0.70, 0.55 + 0.95 * pow(vn(vec2(T * 1.3, 4.0)), 2.0) + 0.25 * vn(vec2(T * 9.0, 1.0)), exp(-dot(v, v)));
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = mix(vec3(0.50, 0.43, 0.36), vec3(0.92, 0.64, 0.38), smoothstep(0.9, -1.4, e.x));
	float n = fb(vec2(W.x * 0.005 - T * 0.018, W.y * 0.016 + Z * 0.002), 4);
	return mix(k, c * a, 1.0 - exp(-Z * (0.00058 + 0.00075 * smoothstep(0.35, 0.75, n) * smoothstep(60.0, 5.0, W.y))));
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	const vec3 FUMEES[11] = { vec3(10.0, 53.0, 146.0), vec3(82.0, 61.0, 176.0), vec3(-34.0, 47.0, 214.0), vec3(-88.0, 57.0, 190.0),
		vec3(146.0, 65.0, 222.0), vec3(44.0, 51.0, 262.0), vec3(-128.0, 59.0, 288.0), vec3(206.0, 67.0, 330.0), vec3(108.0, 55.0, 354.0),
		vec3(-10.0, 61.0, 372.0), vec3(-190.0, 57.0, 340.0) };
	for (int i = 10; i >= 0; i--) {
		vec3 P = FUMEES[i];
		if (Zp < P.z - 6.0 && Zp < 1e5) { continue; }
		float a = float(i);
		vec2 b = sur(P);
		vec2 d = vec2(e.x - b.x, b.y - e.y);
		float h = 0.52 + 0.22 * h1(a + 2.0);
		if (d.x < -0.10 || d.x > h * 1.6 || d.y > h) { continue; }
		vec2 f = panache(d, h, 2.2 * F / P.z, 0.92 + 0.25 * h1(a), 1.05, a);
		float lo = 1.0 - exp(-P.z * 0.0017);
		k = mix(k, mix(mix(vec3(0.085, 0.075, 0.070), vec3(0.80, 0.56, 0.36), f.y * 0.72), vec3(0.80, 0.60, 0.40), lo * 0.6), f.x * (0.86 - 0.3 * lo));
	}
	for (int i = 0; i < 2; i++) {   // gueulards : lueur et étincelles
		vec2 b = sur(vec3(-6.0 + 17.0 * float(i), 36.0, 268.0));
		vec2 d = vec2(e.x - b.x, b.y - e.y);
		float g = 0.6 + 0.8 * vn(vec2(T * 2.1, float(i) * 7.0)) + 0.3 * vn(vec2(T * 13.0, 2.0));
		if (Zp > 262.0) {
			vec2 f = panache(d, 0.20, 0.020, 0.5, 2.4, float(i) + 20.0);
			k = mix(k, vec3(1.6, 0.52, 0.12) * g * exp(-max(d.y, 0.0) * 16.0) + vec3(0.30, 0.20, 0.15), f.x * 0.8);
			k += vec3(1.0, 0.36, 0.08) * g * 0.40 * exp(-length(d) * 20.0);
		}
		vec2 z = vec2(d.x * 70.0 + 0.8 * sin(d.y * 40.0 + T * 3.0), d.y * 70.0 - T * 9.0);
		k += vec3(1.8, 0.7, 0.2) * step(0.86, h2(floor(z) + float(i) * 9.0)) * smoothstep(0.16, 0.02, length(fract(z) - 0.5)) * smoothstep(0.17, 0.0, d.y) * step(0.0, d.y) * smoothstep(0.05 + d.y * 0.3, 0.0, abs(d.x - d.y * 0.2)) * g;
	}
	float t = EV.z < 30.0 ? EV.z * 16.0 - 20.0 : mod(T * 11.0, 520.0) - 120.0;   // un clic dehors : le prochain express
	vec3 P = vec3(-70.0 + t, 13.7, 106.0);
	float s = F / P.z;
	vec2 z = (e - sur(P)) / s;
	vec4 m = lut(vec2(z.x / 46.0 + 0.5, z.y / 5.03 + 0.985), vec2(1.0, 8.0), floor(mod(t * 1.2, 8.0)), 1.9, log2(max(1.0, 1024.0 / (46.0 * s * PXL))));
	m.rgb = mix(m.rgb, vec3(0.80, 0.60, 0.40) * m.a, 0.13);
	if (Zp > 99.0) { k = k * (1.0 - m.a) + m.rgb; }
	vec2 b = vec2(z.x - 20.9, -z.y - 4.7);   // sa vapeur, en bouffées
	if (b.x < 3.0 && b.x > -120.0 && b.y > -2.0 && b.y < 26.0) {
		float x = -b.x;
		float cy = 3.5 + 6.5 * (1.0 - exp(-x * 0.045));
		float w = 1.0 + x * 0.085 + 2.2 * (1.0 - exp(-x * 0.2));
		vec2 q = vec2(b.x * 0.16 + T * 1.9, b.y * 0.20 - T * 0.35);
		float n = fb(q, 5);
		float d = smoothstep(1.0, 0.12, abs(b.y - cy * smoothstep(-2.0, 9.0, x)) / w + (n - 0.5) * 1.7) * smoothstep(-3.0, 0.5, x) * exp(-x * 0.020);
		float l = clamp(0.55 + (n - fb(q + 0.3, 4)) * 4.0 + (b.y - cy) / w * 0.3, 0.0, 1.3);
		k = mix(k, mix(vec3(0.38, 0.33, 0.31), vec3(1.35, 1.05, 0.78), l), d * 0.90);
	}
	return mix(k, vec3(0.10, 0.08, 0.07), 0.8 * vol(e, vec2(1.5 - 3.0 * mod(T * 0.02 + 0.6, 1.0), -0.30 + 0.04 * sin(T * 0.2)), 0.008, 10.0, 7.0));
}

#include "paysage_corps.gdshaderinc"

shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge II : la vallée d'un fleuve au matin, cité de brique crue, palmeraie, barques, fours de potier.

#define HC 24.0
#define ZN 24.0
#define ZF 20000.0
#define KE vec3(0.4949, 0.5283, 0.0)
#define VENT 2.6
#define EXPO 0.50
#define EAUL 0.010
#define EAUE 0.42
#define EAUA 0.10
#define EAUC vec3(0.105, 0.090, 0.052)
#define SOLX -0.95
#define SOLW 0.9
#define SOLC vec3(1.0, 0.78, 0.46)
#define SOLI 2.2
#define REFLET
#include "paysage.gdshaderinc"

float rive(float z) { return -34.0 - 0.05 * z + 58.0 * sin(z / 210.0 + 0.3) * smoothstep(60.0, 320.0, z); }

vec3 barque(float i) {
	float z = mix(300.0, 66.0, mod(T * 0.0085 + i * 0.5, 1.0));
	return vec3(rive(z) - 1.0 + 3.0 * i, 0.02 * sin(T * 1.3 + i), z);
}

vec3 reflet(vec3 k, vec2 r) {
	for (int i = 0; i < 2; i++) {
		vec3 P = barque(float(i));
		vec2 c = sur(P);
		float s = F / P.z;
		vec4 m = lut(vec2((r.x - c.x) / (7.2 * s) + 0.5, (c.y - r.y) / (5.236 * s) + 0.758), vec2(4.0, 2.0), floor(mod(T * 4.0 + float(i) * 3.0, 8.0)), 0.60, 1.5);
		k = k * (1.0 - m.a) + m.rgb * 0.8;
	}
	return k;
}

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec3 k = mix(vec3(1.02, 0.78, 0.52), vec3(0.56, 0.63, 0.70), smoothstep(0.0, 0.26, y));
	k = mix(k, vec3(0.15, 0.33, 0.64), smoothstep(0.10, 0.95, y));
	k += vec3(1.0, 0.66, 0.30) * 0.85 * exp(-length((e - vec2(-1.45, -0.30)) * vec2(0.9, 1.2)) * 1.7);
	vec2 w = vec2(e.x * 0.8, F * 0.30) / (y + 0.13) + vec2(T * 0.008, 0.0);
	float c = nue(w * 1.1, 5);
	float d = smoothstep(0.56, 0.80, c);
	float l = clamp(0.5 - (c - nue(w * 1.1 + vec2(0.13, 0.02), 4)) * 5.0, 0.0, 1.3);
	return mix(k, mix(vec3(0.62, 0.52, 0.48), vec3(1.25, 0.98, 0.70), l), d * 0.70 * smoothstep(0.02, 0.16, y));
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	float o = smoothstep(0.50, 0.72, fb(W.xz * 0.0026 + vec2(T * 0.010, T * 0.003), 4));
	a *= vec3(1.10, 1.0, 0.88) * mix(1.10, 0.38, o);
	b *= 1.05;
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = mix(vec3(0.80, 0.66, 0.48), vec3(1.05, 0.76, 0.46), smoothstep(0.6, -1.4, e.x));
	k = mix(k, c * a, 1.0 - exp(-Z * 0.00024));
	float n = fb(vec2(W.x * 0.006 - T * 0.02, W.z * 0.004), 4);
	return mix(k, c * 1.02 * a, smoothstep(0.45, 0.75, n) * smoothstep(22.0, 3.0, W.y) * smoothstep(140.0, 700.0, Z) * 0.38);
}

const vec3 FOURS[6] = { vec3(40.0, 11.0, 250.0), vec3(118.0, 11.0, 268.0), vec3(-10.0, 10.0, 262.0), vec3(150.0, 11.0, 330.0), vec3(12.0, 5.0, 130.0), vec3(78.0, 32.0, 300.0) };

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	for (int i = 0; i < 6; i++) {
		float a = float(i);
		vec3 P = FOURS[i];
		if (Zp < P.z - 25.0) { continue; }
		vec2 b = sur(P);
		vec2 f = panache(vec2(e.x - b.x, b.y - e.y), i == 5 ? 0.34 : 0.24 + 0.07 * h1(a), 0.004, 0.42 + 0.2 * h1(a + 3.0), 1.0, a + 2.0);
		k = mix(k, mix(vec3(0.42, 0.36, 0.33), vec3(1.10, 0.86, 0.62), f.y), f.x * (i == 5 ? 0.62 : 0.50));
	}
	for (int i = 1; i >= 0; i--) {
		vec3 P = barque(float(i));
		if (Zp < P.z - 12.0) { continue; }
		vec2 c = sur(P);
		float s = F / P.z;
		vec4 m = lut(vec2((e.x - c.x) / (7.2 * s) + 0.5, (e.y - c.y) / (5.236 * s) + 0.758), vec2(4.0, 2.0), floor(mod(T * 4.0 + float(i) * 3.0, 8.0)), 0.60, log2(max(1.0, 176.0 / (7.2 * s * PXL))));
		k = k * (1.0 - m.a) + m.rgb;
		vec2 z = (e - c) / s;   // le sillage
		k += vec3(0.9, 0.78, 0.6) * 0.10 * eau * smoothstep(0.5, 0.0, abs(abs(z.x) - max(0.0, -z.y) * 0.28 - 1.2)) * step(z.y, 0.2) * exp(min(z.y, 0.2) * 0.10) * step(-22.0, z.y);
	}
	// Un vol passe ; un clic dehors en lève un autre.
	float t = mod(T * 0.017 + 0.35, 1.0);
	float b = vol(e, vec2(1.6 - 3.2 * t, -0.27 + 0.05 * sin(T * 0.13)), 0.0085, 13.0, 5.0);
	if (EV.z < 14.0) {
		vec2 c = vec2(EV.x + EV.z * 0.10, min(EV.y, 0.3) - EV.z * 0.055);
		k = mix(k, vec3(0.95, 0.90, 0.82), vol(e, c, 0.012 + 0.0004 * EV.z, 14.0, 31.0) * smoothstep(0.0, 0.4, EV.z) * 0.9);
	}
	k = mix(k, vec3(0.10, 0.075, 0.06), b * 0.85);
	return k + vec3(1.0, 0.8, 0.5) * 0.05 * grain(e, 24.0, vec2(0.5, -0.12), 0.10, 0.80);
}

#include "paysage_corps.gdshaderinc"

shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge III : la baie d'une cité antique en plein jour, trières à la rame, houle, cumulus, phare.

#define HC 30.0
#define ZN 30.0
#define ZF 40000.0
#define KE vec3(0.7491, 0.7171, 0.0)
#define VENT 1.6
#define EXPO 0.48
#define EAUL 0.0035
#define EAUE 0.115
#define EAUA 0.15
#define EAUC vec3(0.010, 0.050, 0.072)
#define SOLX -0.62
#define SOLW 0.62
#define SOLC vec3(1.0, 0.90, 0.70)
#define SOLI 3.4
#define REFLET
#include "paysage.gdshaderinc"

vec3 nef(float i) {
	return i < 0.5 ? vec3(mod(T * 2.6 + 70.0, 420.0) - 250.0, 0.10 * sin(T * 0.8), 262.0) : vec3(170.0 - mod(T * 2.2 + 120.0, 620.0), 0.10 * sin(T * 0.7 + 2.0), 470.0);
}

vec3 reflet(vec3 k, vec2 r) {
	for (int i = 1; i >= 0; i--) {
		vec3 P = nef(float(i));
		vec2 c = sur(P);
		float s = F / P.z;
		vec4 m = lut(vec2((i == 0 ? 1.0 : -1.0) * (r.x - c.x) / (42.0 * s) + 0.5, (c.y - r.y) / (13.78 * s) + 0.906), vec2(2.0, 4.0), floor(mod(T * 4.6 + float(i) * 3.0, 8.0)), 0.95, 1.5);
		k = k * (1.0 - m.a) + m.rgb * 0.75;
	}
	return k;
}

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec3 k = mix(vec3(0.80, 0.82, 0.84), vec3(0.42, 0.60, 0.82), smoothstep(0.0, 0.28, y));
	k = mix(k, vec3(0.13, 0.31, 0.66), smoothstep(0.14, 1.05, y));
	k += vec3(1.0, 0.86, 0.60) * 0.40 * exp(-length((e - vec2(-1.2, -0.55)) * vec2(0.9, 1.0)) * 1.7);
	vec2 w = vec2(e.x * 0.9, F * 0.40) / (y + 0.17) + vec2(T * 0.010, T * 0.002);
	float c = nue(w * 1.25, 6);
	float d = smoothstep(0.49, 0.66, c);
	float l = clamp(0.62 - (c - nue(w * 1.25 + vec2(0.11, 0.05), 5)) * 5.5, 0.0, 1.25);
	return mix(k, mix(vec3(0.50, 0.56, 0.66), vec3(1.32, 1.22, 1.08), l), d * 0.92 * smoothstep(0.0, 0.10, y));
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	a *= mix(1.12, 0.34, smoothstep(0.48, 0.66, fb(W.xz * 0.0021 + vec2(T * 0.011, T * 0.002), 4)));
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) { return mix(k, vec3(0.66, 0.74, 0.82) * a, 1.0 - exp(-Z * 0.000075)); }

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	vec2 b = sur(vec3(-91.0, 33.0, 248.0));   // le feu du phare
	vec2 f = panache(vec2(e.x - b.x, b.y - e.y), 0.30, 0.004, 0.75, 1.1, 4.0);
	if (Zp > 230.0) { k = mix(k, mix(vec3(0.40, 0.40, 0.44), vec3(0.95, 0.92, 0.88), f.y), f.x * 0.55); }
	k += vec3(1.0, 0.45, 0.12) * exp(-dot(e - b, e - b) * 30000.0) * (1.2 + 0.6 * vn(vec2(T * 9.0, 2.0)));
	for (int i = 0; i < 3; i++) {
		float a = float(i);
		vec3 P = vec3(150.0 + a * 46.0, 14.0 + a * 14.0, 360.0 + a * 70.0);
		if (Zp < P.z - 30.0) { continue; }
		b = sur(P);
		f = panache(vec2(e.x - b.x, b.y - e.y), 0.20, 0.003, 0.7, 1.0, a + 8.0);
		k = mix(k, mix(vec3(0.48, 0.48, 0.50), vec3(1.05, 1.0, 0.92), f.y), f.x * 0.40);
	}
	for (int i = 1; i >= 0; i--) {
		vec3 P = nef(float(i));
		if (Zp < P.z - 30.0) { continue; }
		vec2 c = sur(P);
		float s = F / P.z;
		float fl = i == 0 ? 1.0 : -1.0;
		vec2 z = (e - c) / s;
		float x = fl * z.x;   // écume : étrave, rames, sillage
		float ec = smoothstep(1.3, 0.0, abs(z.y - 0.5 - 0.06 * max(0.0, -x))) * smoothstep(-95.0, -16.0, x) * step(x, 19.0) * (0.35 + 0.65 * smoothstep(0.45, 0.75, fb(vec2(z.x * 0.55 - fl * T * 1.4, z.y * 2.0), 4)));
		k = mix(k, vec3(0.88, 0.92, 0.94), ec * 0.62 * eau);
		vec4 m = lut(vec2(x / 42.0 + 0.5, z.y / 13.78 + 0.906), vec2(2.0, 4.0), floor(mod(T * 4.6 + float(i) * 3.0, 8.0)), 0.95, log2(max(1.0, 512.0 / (42.0 * s * PXL))));
		m.rgb = mix(m.rgb, vec3(0.66, 0.74, 0.82) * m.a, 1.0 - exp(-P.z * 0.00016));
		k = k * (1.0 - m.a) + m.rgb;
	}
	float t = mod(T * 0.028, 1.0);
	float o = vol(e, vec2(-1.4 + 2.9 * t, -0.16 + 0.07 * sin(T * 0.17)), 0.011, 8.0, 3.0);
	if (EV.z < 12.0) { o = max(o, vol(e, vec2(EV.x + EV.z * 0.09, min(EV.y, 0.25) - EV.z * 0.06), 0.015, 9.0, 13.0) * smoothstep(0.0, 0.4, EV.z)); }
	return mix(k, vec3(0.95, 0.96, 1.0), o * 0.85);
}

#include "paysage_corps.gdshaderinc"

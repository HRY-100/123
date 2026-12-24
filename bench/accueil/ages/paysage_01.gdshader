shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge I : steppe glaciaire à l'aube, mammouths, campement, neige soufflée.

#define HC 12.0
#define ZN 16.0
#define ZF 30000.0
#define KE vec3(0.2983, 0.4111, 0.1013)
#define VENT 1.0
#define EXPO 1.12
#define EAUL 0.004
#define EAUE 0.35
#define EAUA 0.12
#define EAUC vec3(0.02, 0.03, 0.04)
#include "paysage.gdshaderinc"

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec3 k = mix(vec3(0.92, 0.60, 0.42), vec3(0.42, 0.42, 0.56), smoothstep(0.0, 0.26, y));
	k = mix(k, vec3(0.10, 0.18, 0.38), smoothstep(0.18, 1.05, y));
	k += vec3(1.0, 0.52, 0.22) * 0.75 * exp(-length((e - vec2(1.30, -0.10)) * vec2(0.85, 1.7)) * 1.9);
	vec2 w = vec2(e.x * 0.60, F * 0.17) / (y + 0.09) + vec2(T * 0.012, T * 0.003);
	float c = nue(w, 5);
	float d = smoothstep(0.47, 0.74, c);
	float l = clamp(0.55 + (c - nue(w + vec2(0.13, 0.02), 4)) * 5.0, 0.0, 1.3);
	return mix(k, mix(vec3(0.30, 0.31, 0.42), vec3(1.15, 0.72, 0.48), l), d * 0.78 * smoothstep(0.0, 0.12, y));
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	float o = smoothstep(0.46, 0.70, fb(W.xz * 0.0011 + vec2(T * 0.012, -T * 0.004), 4));
	a *= vec3(1.18, 0.98, 0.82) * mix(1.45, 0.40, o);
	b *= vec3(0.98, 0.94, 0.90);
	c *= 0.75 + 0.45 * vn(vec2(T * 7.0, 1.0)) + 0.15 * sin(T * 23.0);
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	k = mix(k, vec3(0.60, 0.50, 0.54) * a, 1.0 - exp(-Z * 0.00005));
	k = mix(k, vec3(0.86, 0.66, 0.58) * a, 0.40 * smoothstep(104.0, 300.0, Z) * smoothstep(14.0, 0.0, W.y) * smoothstep(1500.0, 500.0, Z));
	// Nappe de brume dans la vallée.
	float n = fb(vec2(W.x * 0.0016 - T * 0.010, W.y * 0.012 + T * 0.004) + 3.0, 5);
	k = mix(k, vec3(0.78, 0.66, 0.66) * a, smoothstep(330.0, 20.0, W.y) * smoothstep(500.0, 3000.0, Z) * smoothstep(0.28, 0.66, n) * 0.82);
	// Neige soufflée au ras du sol.
	float s = fb(vec2(W.x * 0.045 - T * 1.15, W.z * 0.09 + T * 0.10), 3);
	return k + vec3(0.75, 0.72, 0.80) * a * pow(smoothstep(0.54, 0.86, s), 1.5) * 0.26 * smoothstep(420.0, 110.0, Z) * smoothstep(7.0, 0.0, W.y);
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	vec2 b = sur(vec3(-33.8, 2.2, 122.0));
	vec2 f = panache(vec2(e.x - b.x, b.y - e.y), 0.46, 0.006, 0.52, 1.1, 1.0);
	k = mix(k, mix(vec3(0.20, 0.20, 0.27), vec3(0.80, 0.58, 0.46), f.y), f.x * 0.62);
	// Deux files de mammouths, deux petits, leur ombre et leur souffle.
	for (int i = 8; i >= 0; i--) {
		float a = float(i);
		bool pr = i < 3;
		float Zm = pr ? 63.0 + a * 4.5 : 96.0 + a * 2.4;
		if (Zp < Zm - 14.0) { continue; }
		float t = i == 1 || i == 5 ? 0.60 : 0.92 + 0.16 * h1(a + 3.0);
		float X = pr ? mod(T * 1.05 - a * 7.5 + 36.0, 150.0) - 46.0 : mod(T * 1.15 - a * 8.6 - 7.0 * h1(a) + 92.0, 170.0) - 78.0;
		float gl = smoothstep(14.0, 0.0, abs(X - 24.0 - (Zm - 92.0) * 0.2));
		vec2 c = sur(vec3(X, 0.15 - 1.6 * gl, Zm));
		float s = F / Zm * t;
		vec2 v = vec2((e.x - c.x) / (5.9 * s) + 0.5, (e.y - c.y) / (4.056 * s) + 0.945);
		vec4 m = lut(v, vec2(4.0, 3.0), floor(mod(T * (i == 1 || i == 5 ? 14.5 : 10.4) + a * 4.7, 12.0)), 0.27, log2(max(1.0, 256.0 / (5.9 * s * PXL))));
		m.rgb = mix(m.rgb, vec3(0.60, 0.48, 0.50) * m.a, pr ? 0.03 : 0.10);
		vec2 o = (e - c - vec2(-2.6 * s, 0.12 * s)) / vec2(3.6 * s, 0.34 * s);
		k *= 1.0 - 0.42 * smoothstep(1.0, 0.2, length(o)) * step(Zm - 14.0, Zp);
		k = k * (1.0 - m.a) + m.rgb;
		float bt = fract(T * 0.23 + a * 0.37);
		vec2 bu = (e - c - vec2((2.4 + bt * 1.3) * s, (-1.2 - bt * 0.5) * s)) / (s * (0.25 + bt * 1.3));
		k += vec3(0.62, 0.58, 0.64) * 0.22 * (1.0 - bt) * step(bt, 0.6) * smoothstep(1.0, 0.1, length(bu) + 0.6 * (vn(bu * 2.0 + a) - 0.5));
	}
	k = mix(k, vec3(0.03, 0.03, 0.05), vol(e, vec2(-1.5 + 3.0 * mod(T * 0.021, 1.0), -0.30 - 0.06 * sin(T * 0.1)), 0.010, 9.0, 2.0) * 0.8);
	// Neige qui tombe ; un clic dehors lève une rafale.
	float g = EV.z < 5.0 ? exp(-EV.z * 0.6) * 2.2 : 0.0;
	vec2 vt = vec2(1.6 + g * 1.4, 1.35);
	k += vec3(0.80, 0.78, 0.86) * 0.40 * (grain(e, 9.0, vt, 0.075, 0.62) * 0.9 + grain(e + 3.0, 17.0, vt * 1.3, 0.09, 0.58) * 0.65 + grain(e + 7.0, 33.0, vt * 1.8, 0.13, 0.52) * 0.4);
	return mix(k, vec3(0.72, 0.70, 0.78), clamp(g * 0.16 * fb(e * 3.0 - vec2(T * 2.4, 0.0), 4) * 2.0, 0.0, 0.55));
}

#include "paysage_corps.gdshaderinc"

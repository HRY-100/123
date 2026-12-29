shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VII : la ville sous les bombes, ses brasiers, ses ballons de barrage, les projecteurs et la défense aérienne.

#define HC 36.0
#define ZN 30.0
#define ZF 9000.0
#define KE vec3(0.2277, 0.0397, 8.8863)
#define VENT 0.0
#define EXPO 1.30
#define EAUL 0.004
#define EAUE 0.35
#define EAUA 0.12
#define EAUC vec3(0.02, 0.03, 0.04)
#include "paysage.gdshaderinc"

const vec3 FOYERS[7] = { vec3(25.7, 18.0, 97.0), vec3(56.0, 17.0, 115.0), vec3(27.5, 17.0, 138.0), vec3(53.0, 17.0, 142.0),
	vec3(24.5, 15.0, 150.0), vec3(-111.0, 17.0, 221.0), vec3(-104.0, 15.0, 247.0) };

// Canonnade au loin : des rafales de deux ou trois lueurs, de temps en temps. x : force, y : place.
vec2 lueur() {
	float s = T * 0.28;
	float g = floor(s);
	float t = fract(s) / 0.28;
	float f = max(exp(-t * 11.0), max(step(0.13, t) * 0.75 * exp(-(t - 0.13) * 13.0), step(0.34, t) * 0.55 * exp(-(t - 0.34) * 5.0)));
	return vec2(f * step(0.45, h1(g + 0.5)) * (0.55 + 0.45 * h1(g + 7.0)), h1(g + 3.0) * 2.0 - 1.0);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 e = b - a;
	return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0));
}

vec3 ciel(vec2 e) {
	float y = max(-e.y, 0.0);
	vec2 w = vec2(e.x * 0.8, F * 0.26) / (y + 0.17) + vec2(T * 0.022, T * 0.004);
	float n = nue(w * 1.1, 6);
	float d = smoothstep(0.34, 0.70, n);
	float l = clamp(0.5 + (n - nue(w * 1.1 + vec2(0.09, 0.05), 5)) * 5.0, 0.0, 1.3);
	vec3 k = mix(vec3(0.030, 0.034, 0.050), vec3(0.008, 0.012, 0.024), smoothstep(0.0, 0.9, y)) + vec3(0.30, 0.40, 0.62) * 0.05 * exp(-length(e - vec2(0.95, -0.85)) * 1.6);
	k += vec3(0.8, 0.9, 1.0) * etoiles(e, 34.0) * 0.55 * (1.0 - d) * smoothstep(0.1, 0.5, y);
	float br = 0.75 + 0.4 * vn(vec2(T * 1.7, 3.0));
	vec3 f = vec3(1.0, 0.30, 0.07) * (exp(-length((e - vec2(0.62, 0.02)) * vec2(1.1, 1.7)) * 2.1) * 0.20 + exp(-length((e - vec2(-1.02, 0.02)) * vec2(1.2, 1.9)) * 2.6) * 0.10) * br;
	k += f * (0.35 + d * (0.5 + l));
	k = mix(k, k + vec3(0.030, 0.036, 0.052) * l, d);
	vec2 fl = lueur();
	k += vec3(1.0, 0.72, 0.42) * fl.x * exp(-pow((e.x - fl.y) * 2.2, 2.0)) * exp(-y * 6.0) * (0.45 + d);
	for (int i = 0; i < 4; i++) {   // projecteurs : ils fouillent les nuages, un peu du côté de la souris
		float a = float(i);
		float an = 0.45 * sin(T * (0.13 + 0.03 * a) + a * 2.1) - (a - 1.5) * 0.10 + 0.30 * CAM.x;
		vec2 u = vec2(sin(an), -cos(an));
		vec2 v = e - vec2(-1.25 + a * 0.80, 0.03);
		float s = dot(v, u);
		float t = dot(v, vec2(-u.y, u.x)) / (0.005 + s * 0.016);
		float I = 0.8 * exp(-t * t) * smoothstep(0.0, 0.05, s) / (1.0 + max(s, 0.0) * 1.1);
		k += vec3(0.70, 0.84, 1.0) * I * (0.060 + 0.80 * d * d * smoothstep(0.35, 0.75, s) * (0.5 + 0.6 * l));
	}
	return k;
}

void eclairer(inout vec3 a, inout vec3 b, inout vec3 c, vec3 W, vec2 e) {
	float o = smoothstep(0.36, 0.66, fb(W.xz * 0.006 + vec2(T * 0.03, T * 0.006), 4));
	a *= mix(0.62, 0.12, o);
	b *= 0.85 + vec3(5.0, 3.4, 2.0) * lueur().x * 0.35;
	c *= (0.52 + 0.40 * vn(vec2(T * 5.0 + W.x * 0.03, W.z * 0.04)) + 0.18 * vn(vec2(T * 15.0, 2.0))) * 0.70;
}

vec3 air(vec3 k, float a, float Z, vec3 W, vec2 e) {
	vec3 c = vec3(0.030, 0.033, 0.046) + vec3(0.34, 0.105, 0.028) * (exp(-length(e - vec2(0.62, 0.02)) * 3.0) + 0.6 * exp(-length(e - vec2(-1.02, 0.05)) * 3.4)) * 0.50;
	float n = fb(vec2(W.x * 0.009 - T * 0.03, W.y * 0.03 + Z * 0.003), 4);
	return mix(k, c * a, 1.0 - exp(-Z * (0.0011 + 0.0022 * smoothstep(0.4, 0.75, n) * smoothstep(60.0, 10.0, W.y))));
}

float flamme(vec2 d, float h, float w, float g) {
	if (abs(d.x) > w * 1.6 || d.y < -h * 0.15 || d.y > h * 1.4) { return 0.0; }
	vec2 q = vec2(d.x / w, d.y / h);
	float n = fb(vec2(q.x * 2.2 + g * 5.0, q.y * 2.0 - T * 1.9), 4);
	float m = fb(vec2(q.x * 5.0 + g, q.y * 4.0 - T * 3.6), 3);
	return clamp(smoothstep(0.0, 0.55, (1.0 - abs(q.x + (m - 0.5) * 0.7 * q.y)) * (1.05 - q.y) * 1.15 - (n * 0.95 + m * 0.35) * (0.35 + q.y * 0.9)), 0.0, 1.0) * smoothstep(-0.15, 0.02, q.y);
}

vec3 devant(vec3 k, vec2 e, float Zp, float eau) {
	for (int i = 6; i >= 0; i--) {   // les brasiers : flammes, fumée éclairée par-dessous, étincelles
		vec3 P = FOYERS[i];
		vec2 b = sur(P);
		float s = F / P.z;
		vec2 d = vec2(e.x - b.x, b.y - e.y);
		float a = float(i);
		if (Zp > P.z - 9.0) {
			float fl = flamme(d + vec2(0.0, 1.5 * s), 13.0 * s, 9.0 * s, a);
			k = mix(k, mix(vec3(1.5, 0.30, 0.04), vec3(3.6, 1.9, 0.55), fl) * fl, fl * 0.9);
			k += vec3(1.0, 0.32, 0.07) * 0.12 * exp(-length(d) / (16.0 * s));
		}
		float h = i < 5 ? 0.95 : 0.62;
		if (Zp > P.z - 12.0) {
			if (d.y > -0.02 && d.y < h && d.x > -0.2 && d.x < h * 1.2) {
				vec2 f = panache(d - vec2(0.0, 6.0 * s), h, 7.0 * s, 0.62, 1.1, a + 30.0);
				float lu = exp(-max(d.y, 0.0) * 4.6);
				k = mix(k, mix(vec3(0.012, 0.011, 0.013), vec3(0.95, 0.29, 0.070) * lu * 1.05 + vec3(0.034, 0.036, 0.046), f.y), f.x * 0.90);
			}
			vec2 z = vec2(d.x * 46.0 - T * 1.1 + 0.9 * sin(d.y * 30.0 + T * 2.0 + a), d.y * 46.0 - T * 4.2);
			k += vec3(2.0, 0.62, 0.14) * step(0.90, h2(floor(z) + a * 13.0)) * smoothstep(0.15, 0.02, length(fract(z) - 0.5)) * smoothstep(0.42, 0.05, d.y) * step(0.0, d.y) * smoothstep(0.10 + max(d.y, 0.0) * 0.5, 0.0, abs(d.x - d.y * 0.4));
		}
	}
	for (int i = 0; i < 6; i++) {   // ballons de barrage et leurs câbles
		float a = float(i);
		vec3 P = vec3(-120.0 + a * 52.0 + 3.0 * sin(T * 0.11 + a), 92.0 + 22.0 * h1(a + 1.0) + 1.6 * sin(T * 0.23 + a * 2.0), 230.0 + 70.0 * h1(a + 4.0));
		vec2 c = sur(P);
		vec2 z = ro(0.10 * sin(T * 0.2 + a)) * ((e - c) / (F / P.z * 1.25));
		if (Zp <= P.z) { continue; }
		float cable = smoothstep(0.22, 0.05, abs(z.x - 0.3 + z.y * 0.02)) * step(0.0, z.y) * step(z.y, 90.0);
		k = mix(k, k * 0.55 + vec3(0.01), cable * 0.6);
		float r = length(z / vec2(8.6, 3.3));
		float d = (r - 1.0) * 3.3;
		for (int j = 0; j < 3; j++) {
			vec2 y = z - vec2(-8.2, sin(float(j) * 2.1 - 2.1) * 2.4);
			d = min(d, (length(y / vec2(3.6, 1.25)) - 1.0) * 1.25);
		}
		vec3 n = normalize(vec3(z / vec2(8.6, 3.3), sqrt(max(0.02, 1.0 - min(r * r, 0.98)))));
		vec3 l = vec3(0.080, 0.095, 0.130) * (0.25 + 0.75 * max(0.0, dot(n, normalize(vec3(0.6, -0.6, 0.5)))))
				+ vec3(0.55, 0.16, 0.045) * max(0.0, dot(n, normalize(vec3(c.x < 0.6 ? 0.7 : -0.5, 0.75, 0.2)))) * 0.42 * exp(-abs(c.x - 0.62) * 1.1);
		k = mix(k, l, smoothstep(0.25, -0.25, d));
	}
	for (int i = 0; i < 7; i++) {   // une escadre
		float a = float(i);
		vec2 v = (e - vec2(1.7 - mod(T * 0.040 + 0.2, 3.6) + abs(a - 3.0) * 0.085, -0.62 - (a - 3.0) * 0.040)) / 0.0165;
		if (abs(v.x) > 1.3 || abs(v.y) > 1.1) { continue; }
		float d = seg(v, vec2(-0.62, 0.0), vec2(0.62, 0.0)) - 0.075;
		d = min(d, max(abs(v.x + 0.12) - 0.15, abs(v.y) - 0.36));
		d = min(d, max(abs(v.x - 0.56) - 0.07, abs(v.y + 0.10) - 0.15));
		k = mix(k, vec3(0.004, 0.005, 0.007), smoothstep(0.05, -0.03, d));
	}
	for (int i = 0; i < 6; i++) {   // éclats de la défense aérienne
		float a = float(i);
		float t = fract(T * 0.31 + a * 0.173);
		float g = floor(T * 0.31 + a * 0.173);
		vec2 v = e - vec2(h1(g + a * 7.0) * 2.4 - 1.2, -0.36 - 0.42 * h1(g * 1.7 + a * 3.0));
		float d = length(v);
		k += vec3(1.0, 0.66, 0.32) * exp(-t * 26.0) * (2.6 * exp(-d * d * 9000.0) + 0.35 * exp(-d * 22.0));
		k = mix(k, vec3(0.020, 0.019, 0.022), smoothstep(1.0, 0.2, d / (0.010 + 0.026 * (1.0 - exp(-t * 3.0))) + (fb(v * 70.0 + g, 3) - 0.5) * 1.5) * (1.0 - t) * 0.75);
	}
	if (EV.z < 7.0) {   // un clic dehors : une fusée éclairante
		float d = length(e - vec2(EV.x, min(EV.y, -0.18) + EV.z * 0.030));
		float I = exp(-EV.z * 0.32) * smoothstep(0.0, 0.25, EV.z) * (0.85 + 0.2 * vn(vec2(T * 21.0, 3.0)));
		k += vec3(1.0, 0.80, 0.55) * I * (3.0 * exp(-d * d * 9000.0) + 0.28 * exp(-d * 9.0));
		k += k * vec3(6.0, 4.4, 3.0) * I / (1.0 + d * d * 5.0);
	}
	return k + vec3(0.9, 0.42, 0.16) * 0.05 * grain(e, 15.0, vec2(0.8, -0.35), 0.07, 0.82);
}

#include "paysage_corps.gdshaderinc"

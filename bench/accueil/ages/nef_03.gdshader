shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Âge III : la nef, en vraie perspective, devant le paysage. Deux rangées de colonnes doriques, un
// sol de marbre poli où le ciel se reflète, une mosaïque dont les tesselles se retournent quand le
// choix change, deux braseros et des rais de soleil. Places données dans une image de 900 de haut.
#include "nef.gdshaderinc"
#include "marbre_03.gdshaderinc"

uniform sampler2D fond : hint_screen_texture, filter_linear_mipmap, repeat_disable;   // le paysage déjà dessiné
uniform sampler2D mosaiques : filter_nearest, repeat_disable;   // six images de 64 tesselles de côté
uniform vec2 R;
uniform vec3 V;                    // point de fuite et focale
uniform vec3 SO;                   // vers le soleil
uniform vec3 SU;                   // sa lumière
uniform vec3 FC;                   // celle des braseros
uniform vec3 CA;                   // les yeux
uniform vec3 ON = vec3(0.0, 0.0, 9.0);   // dernier clic au sol : place, âge en secondes
uniform vec4 FD;                   // cadre du paysage
uniform float MUR;                 // bord droit du mur
uniform float FE;                  // début de la mosaïque
uniform float T;
uniform float FL = 1.0;             // flamme
uniform float FP = 1.0;             // part de la mosaïque déjà retournée
uniform vec2 FO = vec2(0.5);        // d'où elle se retourne
uniform int M0 = 0;
uniform int M1 = 0;

float rayon(float y) {
	return y > 2.42 ? 0.455 + 0.255 * pow(clamp((y - 2.42) / 0.42, 0.0, 1.0), 0.62) : mix(0.58, 0.455, pow(clamp((y + HE) / 6.5, 0.0, 1.0), 1.35));
}

bool fut(vec3 a, vec3 d, vec2 c, inout float t, inout vec3 n) {
	vec2 q = a.xz - c;
	float A = dot(d.xz, d.xz);
	float B = dot(q, d.xz);
	float C = dot(q, q);
	float r = 0.72;
	float u = 0.0;
	float y = 0.0;
	for (int k = 0; k < 4; k++) {
		float e = B * B - A * (C - r * r);
		if (e < 0.0) { return false; }
		u = (-B - sqrt(e)) / A;
		y = a.y + d.y * u;
		r = rayon(y);
	}
	if (u < 0.05 || u > t || y < -HE || y > 2.84) { return false; }
	t = u;
	vec3 P = a + d * u;
	n = vec3((P.x - c.x) / r, 0.0, (P.z - c.y) / r);
	return true;
}

bool bloc(vec3 a, vec3 d, vec3 c, vec3 h, inout float t, inout vec3 n) {
	vec3 m = 1.0 / d;
	vec3 k = abs(m) * h;
	vec3 q = m * (a - c);
	vec3 t1 = -q - k;
	vec3 t2 = -q + k;
	float N = max(max(t1.x, t1.y), t1.z);
	if (N > min(min(t2.x, t2.y), t2.z) || N < 0.05 || N > t) { return false; }
	t = N;
	n = -sign(d) * step(t1.yzx, t1.xyz) * step(t1.zxy, t1.xyz);
	return true;
}

// Premier objet rencontré : 1 fût, 2 abaque, 3 entablement, 4 sol, 0 rien.
int lance(vec3 a, vec3 d, inout float t, inout vec3 n, inout vec2 id) {
	int m = 0;
	for (int s = -1; s < 2; s += 2) {
		for (int i = 0; i < 7; i++) {
			vec2 c = vec2(float(s) * XC, Z0 + float(i) * DZ);
			if (fut(a, d, c, t, n)) { m = 1; id = c; }
			if (d.y > 0.0 && bloc(a, d, vec3(c.x, 3.02, c.y), vec3(0.73, 0.18, 0.73), t, n)) { m = 2; id = c; }
		}
		if (bloc(a, d, vec3(float(s) * XC, 4.15, Z0 + DZ * 3.0), vec3(0.60, 0.95, DZ * 3.0 + 0.75), t, n)) { m = 3; id = vec2(float(s), 0.0); }
	}
	if (d.y < 0.0) {
		float u = (-HE - a.y) / d.y;
		vec3 P = a + d * u;
		if (u < t && P.z < Z0 + DZ * 6.0 + 1.4 && abs(P.x) < 34.0) { t = u; m = 4; n = vec3(0.0, 1.0, 0.0); }
	}
	return m;
}

vec3 eclaire(vec3 c, vec3 P, vec3 n, float ao, float sp, vec3 d) {
	float sh = 1.0 - omb(P + n * 0.02, SO);
	vec3 k = c * (mix(vec3(0.105, 0.085, 0.07), vec3(0.12, 0.15, 0.22), n.y * 0.5 + 0.5) * ao * 1.15 + SU * max(dot(n, SO), 0.0) * sh * 2.7);
	k += SU * pow(max(dot(n, normalize(SO - normalize(d))), 0.0), 48.0) * sp * sh;
	for (int s = -1; s < 2; s += 2) {
		vec3 f = vec3(float(s) * 2.45, -HE + 1.85, 12.6) - P;
		float l = length(f);
		k += c * FC * max(dot(n, f / l) * 0.7 + 0.3, 0.0) * ao / (1.0 + l * l * 0.55) * 2.4;
	}
	return k;
}

vec3 ciel(vec2 q) {
	if (q.y < FD.y) { return vec3(0.02, 0.022, 0.035); }
	return pow(textureLod(fond, clamp(q, FD.xy, FD.xy + FD.zw) / R, 1.5).rgb, vec3(2.2)) * 0.75;
}

// Le sol : dalles en damier, bande rouge, mosaïque.
vec3 sol(vec3 P, float z, out vec3 n, out float re, out float ao) {
	n = vec3(0.0, 1.0, 0.0);
	float ph = V.z * (6.0 / 64.0) / z;
	vec2 e = vec2((P.x + 3.0) / 6.0, (P.z - FE) / 6.0);
	ao = 1.0 - 0.62 * exp(-max(length(vec2(abs(P.x) - XC, mod(P.z - Z0 + DZ * 0.5, DZ) - DZ * 0.5)) - 0.58, 0.0) * 2.4);
	float on = 0.0;
	if (ON.z < 3.0) {
		vec2 o = P.xz - ON.xy;
		float r = length(o);
		float w = r - ON.z * 4.6;
		on = exp(-w * w * 2.2) * exp(-ON.z * 1.1) * exp(-r * 0.16);
		o *= on * w * 1.6 / max(r, 0.05);
		n = normalize(vec3(o.x, 1.0, o.y));
	}
	if (e.x > 0.0 && e.x < 1.0 && e.y > 0.0 && e.y < 1.0) {
		vec2 g = vec2(e.x, 1.0 - e.y) * 64.0;
		vec2 c = floor(g);
		vec2 f = fract(g) - 0.5;
		float r1 = h2(c);
		float r2 = h2(c + 71.0);
		float th = clamp((FP * 2.05 - length(((c + 0.5) / 64.0 - FO) * vec2(1.0, 0.8)) * 1.15 - r1 * 0.25) / 0.30, 0.0, 1.0) * 3.14159;
		float co = cos(th);
		float si = sin(th);
		vec3 k = texelFetch(mosaiques, ivec2(c) + ivec2(64 * (co > 0.0 ? M0 : M1), 0), 0).rgb;
		f.y = (f.y + si * 0.55 * (r2 * 0.5 + 0.5)) / max(abs(co), 0.07);
		float bo = max(abs(f.x), abs(f.y));
		float jo = smoothstep(0.485, 0.40, bo);
		float fi = smoothstep(1.1, 3.2, ph);
		k *= 0.80 + 0.36 * r1;
		k *= k;
		k = mix(k, k * (0.72 + 0.55 * vn(g * 7.0)), 0.5 * fi);
		float vu = mix(0.86, jo, fi);
		k = mix(vec3(0.055, 0.048, 0.04), k, vu * mix(1.0, step(bo, 0.5), fi * step(0.001, si)));
		n = normalize(n + vec3((r1 - 0.5) * 0.16 + f.x * 0.24 * fi * (1.0 - jo), 0.0, (r2 - 0.5) * 0.16 + si * co * 1.4) * vu);
		re = 0.42 * vu * (1.0 - si * 0.8);
		return max(mix(vec3(dot(k, vec3(0.3, 0.59, 0.11))), k, 1.4), vec3(0.0)) * 0.66 * (1.0 + on * 0.9);
	}
	vec2 q = P.xz;
	vec2 t = q / 1.5;
	vec2 ti = floor(t);
	vec2 tf = abs(fract(t) - 0.5);
	float al = mod(ti.x + ti.y, 2.0);
	vec3 k = marbre(q * 0.62 + ti * 7.3, 2.0 + al * 5.0);
	k = mix(k, k * vec3(0.50, 0.45, 0.43), al * 0.8);
	if (max(abs(P.x) - 3.0, max(FE - P.z, P.z - FE - 6.0)) < 0.16) { k = mix(vec3(0.34, 0.12, 0.09), vec3(0.24, 0.09, 0.07), fb(q * 3.0, 3)); }
	re = 0.5;
	k *= mix(0.55, 1.0, smoothstep(0.5, 0.485, max(tf.x, tf.y))) * (1.0 + on * 0.5);
	return k * k;
}

vec3 colonne(int m, vec3 P, vec2 id, vec3 d, float t, inout vec3 n) {
	vec3 c;
	float ao = 1.0;
	if (m == 1) {
		vec2 q = P.xz - id;
		float f = atan(q.x, q.y);
		c = marbre(vec2(f * 0.9, P.y * 0.55) + id, 3.0);
		if (P.y < 2.36) {   // vingt cannelures
			float l = (fract(f * 20.0 / 6.28318) - 0.5) * 2.0;
			float px = V.z * 0.18 / t;
			n = normalize(n - vec3(n.z, 0.0, -n.x) * l * 0.85 * smoothstep(1.2, 3.5, px));
			ao = mix(0.86, 0.62 + 0.38 * abs(l), smoothstep(1.0, 3.0, px));
		} else {
			ao = P.y < 2.44 ? 0.5 : 0.95;
		}
		float dr = fract((P.y + HE) / 1.62);   // joints des tambours
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.012, min(dr, 1.0 - dr)));
		ao *= 1.0 - 0.5 * exp(-(P.y + HE) * 1.8);
	} else {
		c = marbre(P.zy * 0.5 + P.xy * 0.3, 6.0);
		ao = 0.85;
		if (m == 3) {
			ao = 1.0;
			if (abs(n.x) > 0.5) {
				if (P.y > 4.12 && P.y < 4.98) {   // triglyphes et métopes rouges
					float g = fract(P.z / 1.5);
					if (smoothstep(0.30, 0.31, g) * smoothstep(0.70, 0.69, g) > 0.5) {
						float w = fract((g - 0.3) / 0.4 * 3.0);
						n = normalize(n + vec3(0.0, 0.0, (w - 0.5) * 1.3));
						ao = 0.7 + 0.3 * abs(w * 2.0 - 1.0);
					} else {
						c = mix(c, vec3(0.36, 0.15, 0.11), 0.55);
					}
				}
				if (abs(P.y - 4.06) < 0.06) { ao = 0.75; }
			}
			if (n.y < -0.5) { ao = 0.6; }
		}
	}
	return eclaire(c * c, P, n, ao, 0.16, d);
}

void fragment() {
	vec2 p = UV * R;
	if (p.x < MUR - 2.0) { discard; }
	float j = ign(FRAGCOORD.xy + fract(T * 7.0) * 61.0);
	vec3 d = vec3((p.x - V.x) / V.z, -(p.y - V.y) / V.z, 1.0);
	float t = 60.0;
	vec3 n = vec3(0.0, 1.0, 0.0);
	vec2 id = vec2(0.0);
	int m = lance(CA, d, t, n, id);
	vec3 P = CA + d * t;
	vec3 k = vec3(0.0);
	float al = 1.0;
	if (m == 0) {
		al = 0.0;
		t = 30.0;
	} else if (m == 4) {
		float re;
		float ao;
		vec3 c = sol(P, t, n, re, ao);
		k = eclaire(c, P, n, ao, 0.55 * re, d);
		vec3 v = normalize(d);
		vec3 r = reflect(v, n);
		r.y = abs(r.y);
		float t2 = 40.0;
		vec3 n2 = vec3(0.0, 1.0, 0.0);
		vec2 i2 = vec2(0.0);
		vec3 q = P + vec3(0.0, 0.01, 0.0);
		int m2 = lance(q, r, t2, n2, i2);
		vec3 rf = m2 == 0 || m2 == 4 ? ciel(vec2(p.x + n.x * 160.0, 2.0 * V.y - p.y + n.z * 90.0)) : eclaire(vec3(0.52, 0.48, 0.42), q + r * t2, n2, 0.8, 0.0, r);
		k = mix(k, rf, (0.045 + 0.72 * pow(1.0 - max(dot(-v, n), 0.0), 4.0)) * re * 1.5);
		k *= mix(1.0, 0.62, smoothstep(14.0, 0.0, p.x - MUR) * 0.6);
	} else {
		k = colonne(m, P, id, d, t, n);
	}
	// Braseros de bronze, leur flamme.
	for (int s = -1; s < 2; s += 2) {
		float z = 12.6 - CA.z;
		if (z > t) { continue; }
		vec2 q = (d * z + CA).xy - vec2(float(s) * 2.45, -HE);
		float y = q.y;
		if (abs(q.x) > 1.2 || y < 0.0 || y > 3.4) { continue; }
		float pied = smoothstep(0.035, 0.015, min(abs(abs(q.x) - 0.40 + y * 0.13), abs(q.x * 1.02))) * step(0.0, y) * step(y, 1.25);
		float vasque = smoothstep(0.02, -0.02, length(vec2(q.x / 0.56, (y - 1.55) / 0.36)) - 1.0) * step(y, 1.55);
		float b = max(max(pied, vasque), smoothstep(0.03, 0.01, abs(y - 1.55)) * step(abs(q.x), 0.60));
		k = mix(k, vec3(0.20, 0.115, 0.045) * (0.25 + 1.1 * max(0.0, -q.x * 1.4 + 0.35)) * (SU * 0.8 + 0.1) + FC * vec3(0.5, 0.3, 0.16) * smoothstep(1.0, 1.6, y) * 0.5, b);
		al = max(al, b);
		vec2 f = vec2(q.x, y - 1.52);
		if (f.y > -0.05 && f.y < 1.6) {
			float u = f.y / 1.35;
			float nz = fb(vec2(f.x * 3.4 + float(s) * 7.0, f.y * 2.1 - T * 2.6), 4);
			float w = 0.42 * (1.0 - u * 0.8) * smoothstep(-0.05, 0.18, f.y);
			float fl = smoothstep(w, w * 0.15, abs(f.x + (nz - 0.5) * 0.55 * u)) * smoothstep(1.05, 0.2, u + (0.5 - nz) * 1.1);
			k += mix(vec3(1.7, 0.42, 0.08), vec3(2.2, 1.35, 0.55), fl * fl) * fl * FL * 1.1;
			al = max(al, min(1.0, fl * 1.2));
		}
	}
	// Rais de lumière dans la poussière.
	float pas = (min(t, 24.0) - 2.5) / 16.0;
	float g = 0.0;
	for (int i = 0; i < 16; i++) {
		vec3 q = CA + d * (2.5 + pas * (float(i) + j));
		if (q.y > 5.0 || abs(q.x) > XC + 0.2) { continue; }
		g += (1.0 - omb(q, SO)) * (0.55 + 0.9 * vn(vec2(q.x * 0.5 + q.z * 0.33 - T * 0.07, q.y * 0.6 - T * 0.05))) * exp(-max(q.y + 1.5, 0.0) * 0.16);
	}
	g *= pas * 0.030;
	k += SU * g;
	al = max(al, min(0.9, g * 0.55));
	vec2 vi = (p / R - 0.5) * 1.2;
	k = ton(k * (1.0 - 0.30 * dot(vi, vi)) * 1.02) + (ign(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(k * al, al);
}

shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VII, calculé une fois : le poste de commandement. Murs de béton banché, embrasure, sacs de sable, carte
// d'état-major sur la table, poste de radio en noyer verni.
// Sortie 0 : hauteur, brillance, plan (-1 dehors, 0 mur, 1 sacs, 2 table, 3 poste, 4 cadran, 5 lampes, 6 œil), creux. Sortie 1 : couleur.
#include "poste_07.gdshaderinc"

uniform int sortie = 0;

const vec3 LAITON = vec3(0.55, 0.38, 0.16);

struct Relief {
	float h;
	float g;
	float lv;
	float ao;
	vec3 c;
};

// Pose une pièce : d au bord, hauteur hh, arête adoucie sur ch.
void pose(inout Relief m, float d, float hh, float ch, vec3 c, float g, float lv) {
	float s = smoothstep(0.65, -0.65, d);
	m.ao *= 1.0 - 0.6 * exp(-max(d, 0.0) / 8.0) * (1.0 - s);
	if (s <= 0.0) { return; }
	m.h = mix(m.h, hh + ch * (clamp(-d / ch, 0.0, 1.0) - 1.0), s);
	m.c = mix(m.c, c, s);
	m.g = mix(m.g, g, s);
	if (s > 0.5) {
		m.lv = lv;
		m.ao = mix(m.ao, 1.0 - 0.35 * exp(d / 3.0), s);
	}
}

// Béton banché : planches, veinage pris dans le ciment, trous de coffrage, coulures.
void beton(inout Relief m, vec2 p) {
	vec2 q = p / K;
	float b = floor(q.y / 23.0);
	float f = fract(q.y / 23.0) * 23.0;
	float ve = fb(vec2(q.x * 0.02 + b * 9.0, q.y * 0.55), 4);
	float bord = min(f, 23.0 - f);
	m.c = vec3(0.105, 0.099, 0.088) * (0.62 + 0.35 * ve + 0.35 * fb(q * 0.012 + 4.0, 4) + 0.12 * h1(b)) * mix(0.45, 1.0, smoothstep(0.0, 1.6, bord));
	m.h = (1.8 * ve + 1.2 * fb(q * 0.5, 3) + 1.6 * h1(b + 3.0)) * K - 1.6 * K * smoothstep(1.4, 0.0, bord);
	if (mod(b, 3.0) < 0.5) {
		float d = length(vec2(mod(q.x + 31.0 * mod(b, 2.0), 124.0) - 62.0, q.y - (b + 0.5) * 23.0)) - 3.0;
		m.h -= 5.0 * K * smoothstep(0.7, -0.7, d);
		m.c *= mix(1.0, 0.3, smoothstep(0.7, -0.7, d));
	}
	m.c *= 1.0 - 0.35 * smoothstep(0.55, 0.8, fb(vec2(q.x * 0.05, q.y * 0.006) + 20.0, 4));
	m.g = 0.05;
}

// La table et sa carte, vue de biais.
void carte(inout Relief m, vec2 p) {
	float z = 70.0 / ((p.y - YT) / K + 26.0);
	vec2 q = vec2((p.x - EM.x) / K * z * 0.9, z * 150.0);
	float pb = max(abs(q.x) - 190.0, q.y - 392.0);
	m.lv = 2.0;
	m.h = 6.0 * K;
	m.g = 0.10;
	m.ao = 1.0;
	m.c = vec3(0.050, 0.032, 0.020) * (0.7 + 0.6 * fb(vec2(q.x * 0.02, q.y * 0.3), 4));
	if (pb >= 0.0) { return; }
	float aa = 0.9 * z;
	vec3 pa = vec3(0.38, 0.34, 0.245) * (0.80 + 0.3 * fb(q * 0.02, 4));
	float carreaux = smoothstep(aa + 0.5, 0.2, min(abs(fract(q.x / 38.0) - 0.5) * 38.0, abs(fract(q.y / 38.0) - 0.5) * 38.0) - 0.2);
	vec2 w = q + 28.0 * vec2(fb(q * 0.013, 3) - 0.5, fb(q * 0.013 + 7.0, 3) - 0.5);
	float niveau = smoothstep(0.16, 0.02, abs(fract(fb(q * 0.011 + 3.0, 4) * 9.0) - 0.5) * 0.9 / (1.0 + aa * 0.2));
	float route = min(abs(w.y - 250.0 - 0.25 * w.x), abs(w.x - 40.0 + 0.2 * w.y - 60.0));
	float riviere = abs(w.y - 330.0 + 30.0 * sin(w.x * 0.02));
	float ville = step(0.45, h2(floor(q / 9.0))) * smoothstep(80.0, 20.0, length(q - vec2(0.0, 270.0)));
	pa = mix(pa, vec3(0.20, 0.13, 0.07), niveau * 0.45);
	pa = mix(pa, vec3(0.10, 0.17, 0.21), smoothstep(5.0, 3.0, riviere) * 0.8);
	pa = mix(pa, vec3(0.16, 0.21, 0.10), smoothstep(0.55, 0.62, fb(q * 0.02 + 11.0, 3)) * 0.35);
	pa = mix(pa, vec3(0.09, 0.075, 0.06), ville * 0.75);
	pa = mix(pa, vec3(0.32, 0.09, 0.05), smoothstep(2.4, 1.2, route) * 0.85);
	pa = mix(pa, vec3(0.08), carreaux * 0.35);
	const vec2 A = vec2(150.0, 215.0);   // une flèche et un cercle au crayon gras
	const vec2 B = vec2(38.0, 262.0);
	vec2 u = normalize(B - A);
	float t;
	float d = seg(q + vec2(0.0, 14.0 * sin((q.x - 38.0) / 112.0 * 3.14)), A, B, t) - 2.6 - 1.5 * (1.0 - t);
	d = min(d, max(abs(dot(q - B, vec2(-u.y, u.x))) - 9.0 + dot(q - B, u) * 0.8, -dot(q - B, u) - 3.0));
	pa = mix(pa, vec3(0.42, 0.035, 0.02), smoothstep(1.4, -0.6, d) * (0.65 + 0.35 * vn(q * 1.3)));
	vec2 c = q - vec2(0.0, 275.0);
	pa = mix(pa, vec3(0.03, 0.07, 0.22), smoothstep(1.8, 0.4, abs(length(c * vec2(1.0, 1.15)) - 46.0 - 3.0 * sin(atan(c.y, c.x) * 2.0)) - 1.0) * (0.6 + 0.4 * vn(q * 1.3)));
	m.c = mix(m.c, pa, smoothstep(0.0, -3.0, pb));
	m.h = mix(m.h, 7.0 * K + 0.6 * K * fb(q * 0.08, 3), smoothstep(0.0, -2.0, pb));
}

void sacs(inout Relief m, vec2 p) {
	for (int r = 0; r < 3; r++) {
		float y = YT - 32.0 * K + float(r) * 15.5 * K;
		for (int s = 0; s < 2; s++) {
			float decale = float(r) * 0.37 * 62.0 * K;
			float x = (p.x + decale) / (62.0 * K);
			float i = floor(x) + (fract(x) > 0.5 ? float(s) : -float(s));
			float a = (h2(vec2(i + 50.0, float(r) + float(s) * 4.0)) - 0.5) * 0.16;
			vec2 v = tourner(a) * (p - vec2((i + 0.5) * 62.0 * K - decale, y + (h1(i + float(r)) - 0.5) * 3.0 * K)) / K;
			vec2 n = abs(v / vec2(33.0, 9.8));
			float e = pow(n.x, 3.2) + pow(n.y, 2.3);
			if (e >= 1.15 || (s == 0 && e >= 1.0)) { continue; }
			float t = smoothstep(0.6, -0.6, (pow(e, 0.42) - 1.0) * 9.0);
			float toile = sin(v.x * 2.1 + v.y * 0.2) * sin(v.y * 2.1);
			m.h = mix(m.h, (12.0 + 13.0 * sqrt(max(0.0, 1.0 - e))) * K + 2.0 * K * fb(v * 0.09 + i * 3.0, 3) + 0.45 * K * toile, t);
			m.c = mix(m.c, vec3(0.165, 0.132, 0.085) * (0.65 + 0.35 * fb(v * 0.12 + i, 3) + 0.12 * toile) * (0.75 + 0.4 * h1(i * 3.0 + float(r))), t);
			if (t > 0.5) {
				m.lv = 1.0;
				m.g = 0.05;
				m.ao = smoothstep(1.02, 0.55, e) * 0.65 + 0.35;
			}
			m.c *= 1.0 - 0.4 * t * smoothstep(1.2, 0.3, abs(abs(v.x) - 27.5));
		}
	}
}

void poste(inout Relief m, vec2 p) {
	float k = K;
	vec2 v = p - RA.xy;   // caisse de noyer verni, coins du haut arrondis, façade en retrait
	float rr = 26.0 * k;
	vec2 u = vec2(abs(v.x), v.y) - vec2(RA.z - rr, -RA.w + rr);
	float d = u.x > 0.0 && u.y < 0.0 ? length(u) - rr : max(abs(v.x) - RA.z, abs(v.y) - RA.w);
	vec2 g = v / k;
	float ve = fb(vec2(g.x * 0.012 + 3.0 * fb(g * 0.01, 3), g.y * 0.16), 5);
	float cerne = sin(g.y * 0.42 + 9.0 * fb(vec2(g.x * 0.009, g.y * 0.03), 3) + ve * 5.0);
	pose(m, d, 34.0 * k, 9.0 * k, mix(vec3(0.115, 0.046, 0.020), vec3(0.036, 0.0145, 0.0080), clamp(smoothstep(-0.7, 0.9, cerne) * 0.75 + 0.35 * ve, 0.0, 1.0)), 0.42, 3.0);
	pose(m, d + 15.0 * k, 29.0 * k, 2.0 * k, mix(vec3(0.080, 0.031, 0.014), vec3(0.026, 0.011, 0.0065), smoothstep(-0.6, 0.8, sin(g.x * 0.30 + 7.0 * fb(vec2(g.x * 0.03, g.y * 0.008), 3)))), 0.40, 3.0);
	pose(m, abs(d + 15.0 * k) - 1.1 * k, 33.0 * k, 0.8 * k, LAITON, 0.8, 3.0);
	if (HA.z > 0.0) {   // toile du haut-parleur derrière ses baguettes
		vec2 q = p - HA.xy;
		d = boite(q, HA.zw - 6.0 * k) - 6.0 * k;
		pose(m, d - 3.0 * k, 33.0 * k, 2.0 * k, LAITON, 0.78, 3.0);
		if (d < 0.0) {
			g = q / k;
			float t = sin(g.x * 2.6) * sin(g.y * 2.6);
			m.h = 22.0 * k + 0.5 * k * t;
			m.c = vec3(0.20, 0.135, 0.065) * (0.55 + 0.25 * t + 0.4 * fb(g * 0.12, 3));
			m.g = 0.08;
			m.lv = 3.0;
			m.ao = smoothstep(0.0, -9.0 * k, d) * 0.6 + 0.25;
			pose(m, max(abs(fract(q.x / (HA.z * 0.5) + 0.5) - 0.5) * HA.z * 0.5 - 3.4 * k, d), 31.0 * k, 2.4 * k, vec3(0.060, 0.024, 0.012), 0.42, 3.0);
		}
	}
	if (TU.z > 0.0) {
		d = boite(p - TU.xy, TU.zw - 5.0 * k) - 5.0 * k;
		pose(m, d - 3.0 * k, 33.0 * k, 2.0 * k, LAITON, 0.8, 3.0);
		if (d < 0.0) { m = Relief(10.0 * k, 0.1, 5.0, smoothstep(0.0, -7.0 * k, d), vec3(0.012, 0.009, 0.007)); }
	}
	d = boite(p - VE.xy, VE.zw - 7.0 * k) - 7.0 * k;
	pose(m, d - 4.0 * k, 34.0 * k, 3.0 * k, LAITON, 0.82, 3.0);
	if (d < 0.0) { m = Relief(24.0 * k, 0.3, 4.0, smoothstep(0.0, -9.0 * k, d), vec3(0.0)); }
	d = length(p - OE.xy) - OE.z;
	pose(m, d - 4.0 * k, 35.0 * k, 3.0 * k, LAITON, 0.82, 3.0);
	if (d < 0.0) { m = Relief(24.0 * k, 0.3, 6.0, 1.0, vec3(0.0)); }
	if (IN.z > 0.0) {
		d = boite(p - IN.xy, IN.zw);
		pose(m, d - 2.5 * k, 33.0 * k, 1.6 * k, LAITON, 0.8, 3.0);
		if (d < 0.0) { m = Relief(30.0 * k + 0.3 * k * vn(p * 0.8), 0.36, 3.0, smoothstep(0.0, -5.0, d) * 0.5 + 0.5, vec3(0.42, 0.36, 0.25) * (0.78 + 0.3 * fb(p * 0.03, 3))); }
	}
}

void fragment() {
	vec2 p = UV * R;
	Relief m = Relief(0.0, 0.05, 0.0, 1.0, vec3(0.0));
	beton(m, p);
	float d = boite(p - EM.xy, EM.zw) - 2.0;   // embrasure ébrasée
	float e = 11.0 * K;
	if (d <= 0.0) {
		m = Relief(0.0, 0.05, -1.0, 1.0, vec3(0.0));
	} else if (d < e) {
		m.h -= (1.0 - d / e) * 13.0 * K;
		m.c *= 0.95;
		m.ao *= 0.45 + 0.55 * d / e;
	}
	if (p.y > YT) { carte(m, p); }
	if (p.y > YT - 46.0 * K && p.y < YT + 9.0 * K && p.x > RA.x + RA.z - 20.0 * K) { sacs(m, p); }
	poste(m, p);
	COLOR = sortie == 0 ? vec4(m.h, m.g, m.lv, m.ao) : vec4(m.c, 1.0);
}

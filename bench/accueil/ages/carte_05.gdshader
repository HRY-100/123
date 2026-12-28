shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge V, la table du cartographe à la lumière d'une fenêtre : la carte marine gravée, la loupe de laiton
// et sa vignette au burin, le compas à pointes sèches qui marche d'un port à l'autre, la lunette d'approche.
#include "table_05.gdshaderinc"

uniform sampler2D relief : filter_linear, repeat_disable;    // hauteur, grain, papier, creux
uniform sampler2D couleur : filter_linear, repeat_disable;   // couleur, table
uniform sampler2D plume : filter_linear, repeat_disable;     // rouge : encre brune ; vert : mots ; bleu : encre rouge
uniform sampler2D cote : filter_linear, repeat_disable;      // distance à la côte, négative à terre
uniform sampler2D vignette : filter_linear, repeat_disable;
uniform sampler2D navire : filter_linear_mipmap, repeat_disable;
uniform float T;
uniform float EN;                  // la lumière gagne la table
uniform float SO;                  // une fenêtre est ouverte : la table s'assombrit
uniform float VG;                  // la vignette se grave dans la loupe
uniform float Q;                   // passage du port quitté au port choisi
uniform float KE = 1.5;            // taille du dessin
uniform vec2 CAM;
uniform vec3 LO;                   // loupe : milieu, rayon
uniform vec4 S0;                   // nom quitté, nom choisi
uniform vec4 S1;
uniform vec3 NA;                   // navire : place, taille
uniform vec4 DV;                   // les deux pointes du compas
uniform vec4 DW;                   // sa tête, son lever, sa présence
uniform vec4 LU;                   // lunette, d'un bout à l'autre
uniform vec3 PR[4];                // piqûres
uniform vec4 BL[8];                // taches d'encre
uniform vec4 VI[9];                // titre, ligne du bas, coin et noms : la mer s'y tait
uniform vec4 CT;                   // cartouche

const vec3 SL = vec3(-0.60, -0.47, 0.645);
varying flat vec3 soleil;

void vertex() { soleil = mix(vec3(0.95, 0.62, 0.40), vec3(1.0, 0.935, 0.82), smoothstep(0.2, 1.0, EN)) * EN; }

float seg(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 e = b - a;
	t = clamp(dot(p - a, e) / max(dot(e, e), 1e-4), 0.0, 1.0);
	return length(p - a - e * t);
}

// Lumière d'une fenêtre à croisillons, nuages compris.
float baie(vec2 q) {
	vec2 u = mat2(vec2(0.94, 0.34), vec2(-0.52, 0.86)) * (q - MA.xy) / max(MA.z, 200.0) + vec2(sin(T * 0.045) * 0.22, cos(T * 0.037) * 0.08);
	vec2 a = abs(fract(u * vec2(1.05, 0.92) + 0.5) - 0.5);
	float m = smoothstep(0.030, 0.120, a.x) * smoothstep(0.030, 0.120, a.y);
	float e = smoothstep(1.55, 1.05, abs(u.x)) * smoothstep(1.7, 1.2, abs(u.y));
	return mix(0.56, 1.0, m * e) * mix(0.78, 1.06, smoothstep(0.30, 0.75, fb(vec2(T * 0.055, 3.0) + u * 0.25, 3)));
}

float haut(vec2 q) { return textureLod(relief, q / R, 0.0).r; }

float taille(float x, float pas, float ep, float w) { return smoothstep(w, -w, abs(fract(x / pas) - 0.5) * 2.0 - ep); }

// Burin : tailles croisées dont l'épaisseur suit la valeur de gris.
float burin(vec2 q, float g, float w) {
	vec2 d = vec2(0.9004, 0.4350);
	vec2 n = vec2(-d.y, d.x);
	float s = dot(q, n) + 1.1 * sin(dot(q, d) * 0.045);
	float c = dot(q, d) + 0.9 * sin(dot(q, n) * 0.05);
	float i = taille(s, 2.35, clamp((0.90 - g) * 1.30, 0.0, 0.97), w * 0.75);
	i = max(i, taille(c, 2.5, clamp((0.52 - g) * 1.7, 0.0, 0.92), w * 0.75) * step(g, 0.54));
	return max(i, taille((s + c) * 0.7071, 2.3, clamp((0.22 - g) * 3.0, 0.0, 0.9), w) * step(g, 0.24));
}

float dedans(vec2 q, vec4 s) { return step(s.x, q.x) * step(q.x, s.x + s.z) * step(s.y, q.y) * step(q.y, s.y + s.w); }

// Lignes d'eau parallèles à la côte, lavis, terre.
vec3 lavis(vec3 c, float d, float en, float libre) {
	float l = 0.0;
	const vec2 LIGNES[4] = { vec2(4.5, 0.75), vec2(9.5, 0.5), vec2(16.0, 0.32), vec2(24.0, 0.2) };
	for (int i = 0; i < 4; i++) { l += LIGNES[i].y * smoothstep(0.95, 0.25, abs(d - LIGNES[i].x * KE)); }
	c = mix(c, c * vec3(0.72, 0.82, 0.80), smoothstep(17.0, 9.0, d / KE) * smoothstep(-1.0, 1.0, d) * 0.75);
	c = mix(c, c * vec3(0.98, 0.88, 0.66), smoothstep(1.5, -1.5, d) * 0.42);
	return mix(c, vec3(0.115, 0.085, 0.065), min(l, 1.0) * 0.8 * en * libre);
}

vec3 carte(vec2 q) {
	vec3 c = textureLod(couleur, q / R, 0.0).rgb;
	if (textureLod(relief, q / R, 0.0).b > 0.5) {
		vec3 u = textureLod(plume, q / R, 0.0).rgb;
		float d = textureLod(cote, q / R, 0.0).r;
		float en = smoothstep(0.0, 0.35, EN * 1.5 - (q.y - MA.y + MA.w) / (2.0 * MA.w) * 0.9 - vn(q * 0.05) * 0.2);   // la carte se dessine de haut en bas
		vec2 m = MA.zw - abs(q - MA.xy) - 23.0;
		float libre = smoothstep(0.0, 1.5, min(m.x, m.y));
		float vide = 1.0;
		for (int i = 0; i < 9; i++) { vide *= smoothstep(-2.0, 7.0, boite(q - VI[i].xy, VI[i].zw)); }
		float titre = smoothstep(-0.7, 0.7, boite(q - CT.xy, CT.zw));
		c = mix(c, lavis(c, d, en, mix(0.27, 1.0, vide)), libre * titre);
		float mer = smoothstep(4.0, 9.0, d) * libre * vide;
		if (mer > 0.05) {   // mer gravée : petites vagues qui avancent par rangs
			float ra = floor(q.y / 10.0);
			vec2 w = vec2((q.x + T * (3.0 + h2(vec2(ra, 1.0)) * 3.0) + h2(vec2(ra, 7.0)) * 60.0) / 25.0, q.y / 10.0);
			float ci = floor(w.x);
			float f = fract(w.x);
			float y = (fract(w.y) - 0.5) * 10.0 - 1.9 * sin(f * 6.283 + T * 1.1 + ci) * smoothstep(0.0, 0.25, f) * smoothstep(1.0, 0.75, f);
			c = mix(c, vec3(0.20, 0.22, 0.21), smoothstep(0.72, 0.12, abs(y)) * smoothstep(0.05, 0.2, f) * smoothstep(0.95, 0.75, f) * step(0.42, h2(vec2(ci, ra) + 13.0)) * mer * 0.52 * en);
		}
		{   // navire : même gravure, à l'encre, qui suit sa route
			float r = 0.05 * sin(T * 1.3);
			vec2 s = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * (q - NA.xy) / NA.z;
			vec2 k = s * 0.5 + vec2(0.5, 0.47);
			if (k.x > 0.0 && k.x < 1.0 && k.y > 0.02 && k.y < 0.83) {
				float t = textureLod(navire, k, 1.5).r;
				c = mix(c, vec3(0.14, 0.11, 0.09), smoothstep(0.70, 0.30, t) * 0.92 * en);
				c = mix(c, vec3(0.90, 0.86, 0.76), smoothstep(0.80, 0.92, t) * step(length(s * vec2(1.0, 1.15)), 0.80) * 0.55 * en);
			}
			float si = 0.0;
			for (float i = 0.0; i < 3.0; i++) {
				vec2 a = q - NA.xy - vec2(-NA.z * (0.75 + 0.34 * i), NA.z * 0.42 + i * 1.6);
				si = max(si, smoothstep(0.9, 0.2, abs(a.y + 1.2 * sin(a.x * 0.4 + T * 2.0))) * smoothstep(9.0, 5.0, abs(a.x)));
			}
			c = mix(c, vec3(0.2, 0.2, 0.19), si * 0.6 * en);
		}
		c = mix(c, vec3(0.115, 0.085, 0.065), u.r * 0.88 * en);
		c = mix(c, vec3(0.52, 0.13, 0.085), u.b * 0.88 * en);
		// noms des ports : le choix passe à l'encre rouge, souligné d'un trait de plume
		float choisi = max(dedans(q, S1) * smoothstep(-0.05, 0.05, Q * 1.1 - (q.x - S1.x) / S1.z), dedans(q, S0) * (1.0 - Q));
		c = mix(c, mix(vec3(0.085, 0.06, 0.045), vec3(0.50, 0.075, 0.045), choisi), smoothstep(0.25, 0.6, u.g) * en * 0.97);
		for (int i = 0; i < 2; i++) {
			vec4 s = i == 0 ? S1 : S0;
			float pr = i == 0 ? Q : 1.0 - Q;
			float t = (q.x - s.x) / s.z;
			float y = q.y - s.y - s.w - 1.0 - 2.2 * sin(t * 5.6 + 0.4) * (1.0 - t) - 1.5 * t;
			float w = 0.35 + 1.25 * pow(sin(clamp(t, 0.0, 1.0) * 3.14), 0.7);
			c = mix(c, vec3(0.50, 0.075, 0.045), smoothstep(w + 0.5, w - 0.3, abs(y)) * step(0.0, t) * step(t, pr) * step(0.01, pr) * (i == 0 ? 0.95 : pr * 0.9) * en);
		}
		for (int i = 0; i < 4; i++) { c = mix(c, vec3(0.45, 0.08, 0.05), smoothstep(2.6, 1.4, length(q - PR[i].xy)) * PR[i].z); }
		for (int i = 0; i < 8; i++) {
			vec4 s = BL[i];
			if (s.w <= 0.0) { continue; }
			vec2 z = q - s.xy;
			float l = length(z);
			if (l > s.z * 2.0) { continue; }
			float a = atan(z.y, z.x);
			float r = s.z * (1.0 + 0.56 * (vn(vec2(a * 2.6 + s.x, s.y)) - 0.5) + 0.12 * sin(a * 9.0 + s.x));
			float fe = smoothstep(r * 1.32, r * 0.96, l + (vn(q * 0.5) - 0.5) * 5.0) * 0.35;
			c = mix(c, vec3(0.055, 0.045, 0.06), max(smoothstep(r + 1.0, r - 1.0, l) * 0.95, fe) * min(1.0, s.w * 1.4));
		}
	}
	return c * c;
}

vec3 laiton(vec3 n, float u) {
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	float w = max(dot(r, SL), 0.0);
	float b = max(dot(r, vec3(0.66, 0.60, 0.45)), 0.0);
	float e = 0.055 + 0.10 * smoothstep(-0.6, 0.6, -r.y) + 0.34 * pow(w, 3.0) + 0.95 * pow(w, 16.0) + 0.20 * pow(b, 5.0);
	return mix(vec3(0.88, 0.58, 0.23), vec3(1.0, 0.80, 0.50), pow(w, 16.0) * 0.6) * e * (1.0 - 0.30 * u) * 1.25 + vec3(1.0, 0.92, 0.74) * pow(w, 90.0) * 1.1;
}

vec3 rond(vec2 pn, float x) { return normalize(vec3(pn * x, sqrt(max(0.02, 1.0 - x * x)))); }

void poser(inout vec3 k, inout float al, vec3 c, float a) {
	k = mix(k, c, a);
	al = max(al, a);
}

void loupe(vec2 p, vec2 v, float r, inout vec3 k, inout float al) {
	const vec2 D = vec2(0.8, 0.6);
	const vec2 N = vec2(-0.6, 0.8);
	float s = dot(v, D) - LO.z;
	float t = dot(v, N);
	float w = 5.2 + 3.0 * smoothstep(3.4, 2.2, abs(s - 13.0)) + 3.4 * smoothstep(3.6, 2.4, abs(s - 24.0)) + smoothstep(26.0, 28.0, s) * (1.6 + 1.9 * sin((s - 27.0) * 0.035) + 0.9 * smoothstep(0.0, 40.0, s - 27.0));
	if (s > 4.0 && s < 172.0 && abs(t) < w + 0.7) {   // le manche : deux bagues, puis l'ébène
		float am = (s - 13.0) / 3.0 * step(abs(s - 13.0), 3.0) + (s - 24.0) / 3.2 * step(abs(s - 24.0), 3.2);
		vec3 n = normalize(rond(N, t / w) + vec3(D * am * 0.7, 0.0));
		vec3 c = s < 27.0 ? laiton(n, 0.0) : vec3(0.105, 0.045, 0.025) * (0.7 + 0.6 * fb(vec2(s * 0.05, t * 0.6), 3)) * (0.16 + 1.25 * max(dot(n, SL), 0.0)) + vec3(1.0, 0.9, 0.75) * pow(max(dot(reflect(vec3(0.0, 0.0, -1.0), n), SL), 0.0), 30.0) * 0.5;
		poser(k, al, c * mix(0.35, 1.0, baie(p)) * (soleil * 0.9 + 0.10), smoothstep(w + 0.7, w - 0.5, abs(t)));
	}
	float d = r - LO.z - 4.2;
	if (abs(d) < 5.6) {   // le cercle, molleté
		float x = clamp(d / 5.0, -1.0, 1.0);
		x = abs(x) < 0.42 ? x * 1.3 : sign(x) * (0.45 + (abs(x) - 0.42) * 0.95);
		vec2 e = v / r;
		float st = 0.5 + 0.5 * sin(atan(v.y, v.x) * 150.0);
		vec3 n = normalize(rond(e, x) + vec3(vec2(-e.y, e.x) * (st - 0.5) * 0.34 * step(abs(d), 2.1), 0.0));
		vec3 c = laiton(n, vn(v * 0.12) * 0.6) * (1.0 - 0.5 * smoothstep(0.7, 0.0, abs(abs(d) - 2.3))) * mix(0.55, 1.0, baie(p));
		poser(k, al, c * (soleil * 0.95 + 0.08), smoothstep(5.4, 4.6, abs(d)));
	}
}

// Lunette d'approche : tubes emboîtés, gaine de cuir, bagues tournées.
void lunette(vec2 p, inout vec3 k, inout float al) {
	vec2 e = LU.zw - LU.xy;
	float L = length(e);
	e /= L;
	vec2 pn = vec2(-e.y, e.x);
	float s = dot(p - LU.xy, e);
	float u = s / L;
	float t = dot(p - LU.xy, pn);
	if (u < -0.4 || u > 1.012 || abs(t) > 21.0) { return; }
	float w = 16.0 - 3.0 * smoothstep(-1.0, 1.0, s - 0.46 * L) - 2.6 * smoothstep(-1.0, 1.0, s - 0.74 * L);
	float bg = 0.0;
	float ax = 0.0;
	float om = 1.0;
	const vec3 BAGUES[6] = { vec3(0.03, 5.0, 3.0), vec3(0.452, 5.0, 3.0), vec3(0.735, 5.0, 3.0), vec3(0.985, 5.0, 3.0), vec3(0.23, 3.0, 1.6), vec3(0.955, 2.0, 1.4) };
	for (int i = 0; i < 6; i++) {
		float dm = BAGUES[i].y;
		float d = s - BAGUES[i].x * L;
		float b = smoothstep(dm + 0.6, dm - 0.6, abs(d));
		w += b * BAGUES[i].z * sqrt(max(0.35, 1.0 - d * d / (dm * dm) * 0.6));
		bg = max(bg, b);
		ax += b * d / dm * 0.75;
		om *= 1.0 - 0.55 * smoothstep(dm + 7.0, dm, abs(d)) * (1.0 - b);
	}
	float x = clamp(t / w, -1.0, 1.0);
	vec3 n = normalize(rond(pn, x) + vec3(e * ax, 0.0));
	vec3 c;
	if (bg > 0.5 || s > 0.46 * L) {
		c = laiton(n, vn(vec2(s * 0.55, t * 0.12)) * 0.5 + fb(vec2(s * 0.03, t * 0.1), 3) * 0.8);
	} else {
		float or = smoothstep(0.085, 0.035, abs(abs(fract(s / 19.0) - 0.5) - abs(asin(x)) * 0.30));
		c = mix(vec3(0.105, 0.022, 0.018) * (0.75 + 0.5 * vn(p * 0.9)), vec3(0.42, 0.28, 0.10), or * 0.8) * (0.10 + 1.1 * max(dot(n, SL), 0.0)) + vec3(1.0, 0.85, 0.7) * pow(max(dot(reflect(vec3(0.0, 0.0, -1.0), n), SL), 0.0), 14.0) * 0.10;
	}
	poser(k, al, c * om * (soleil * 0.95 + 0.09) * mix(0.62, 1.0, baie(p)), smoothstep(w + 0.7, w - 0.5, abs(t)) * smoothstep(L + 4.7, L + 3.5, s) * smoothstep(-0.5, 1.0, s + 0.4 * L));
}

void compas(vec2 p, inout vec3 k, inout float al) {
	for (int i = 0; i < 2; i++) {
		vec2 f = i == 0 ? DV.xy : DV.zw + vec2(0.0, -DW.z * 16.0);
		float t;
		float d = seg(p, f, DW.xy, t);
		float w = t < 0.40 ? mix(0.8, 2.6, t / 0.40) : mix(3.6, 4.8, (t - 0.4) / 0.6);
		vec2 e = normalize(DW.xy - f + vec2(0.0, 1e-3));
		vec2 pn = vec2(-e.y, e.x);
		vec3 n = rond(pn, clamp(dot(p - f, pn) / w, -1.0, 1.0));
		vec3 c = t < 0.40 ? vec3(0.40, 0.42, 0.45) * (0.15 + max(dot(n, SL), 0.0)) + pow(max(dot(reflect(vec3(0.0, 0.0, -1.0), n), SL), 0.0), 20.0) * 0.8 : laiton(n, 0.0);
		poser(k, al, c * (soleil + 0.08), smoothstep(w + 0.6, w - 0.5, d) * DW.w);
	}
	vec2 v = p - DW.xy;
	float d = length(v);
	poser(k, al, laiton(normalize(vec3(v / 7.5 * 0.8, 1.0)), 0.0) * (d < 2.4 ? 0.35 : 1.0) * (soleil + 0.08), smoothstep(8.0, 7.0, d) * DW.w);
}

void fragment() {
	vec2 p = UV * R;
	vec4 m0 = textureLod(relief, UV, 0.0);
	vec2 q = clamp(p - CAM * (m0.r - 28.0) / 40.0, vec2(1.0), R - 1.0);
	float al = textureLod(couleur, q / R, 0.0).a;
	vec3 k = vec3(0.0);
	vec2 lv = p - LO.xy;
	float lr = length(lv);
	float rr = lr / LO.z;
	bool verre = rr < 1.0;
	const vec2 VERS = vec2(-0.7873, -0.6166);   // d'où vient le jour, à plat
	if (al > 0.003 || verre) {
		vec2 qs = verre ? LO.xy + lv * mix(0.60, 1.02, pow(rr, 3.2)) : q;
		vec3 c = carte(qs);
		vec2 x = vec2(1.1, 0.0);
		vec3 n = normalize(vec3(-0.34 * vec2(haut(qs + x) - haut(qs - x), haut(qs + x.yx) - haut(qs - x.yx)), 1.0));
		float lw = baie(q);
		float papier = textureLod(relief, qs / R, 0.0).b;
		if (verre) {
			if (rr > 0.62) {   // le bord du verre sépare les couleurs
				float dz = 0.030 * pow(rr, 4.0);
				c.r = carte(LO.xy + (qs - LO.xy) * (1.0 + dz)).r;
				c.b = carte(LO.xy + (qs - LO.xy) * (1.0 - dz)).b;
			}
			vec2 u = lv / LO.z * (0.92 + 0.16 * rr * rr);
			float gr = smoothstep(0.0, 0.30, VG * 1.35 - length(u - vec2(-0.2, 0.25)) * 0.55 - 0.12 * vn(lv * 0.12));
			if (gr > 0.0) {
				float g = textureLod(vignette, u * 0.52 + 0.5, 0.0).r;
				float grain;
				vec3 pp = verge(lv * 1.4 + 99.0, grain);
				vec3 grave = mix(pp * pp, vec3(0.012, 0.009, 0.007), burin(lv + 200.0, mix(1.0, g, min(1.0, gr * 1.2) * smoothstep(0.99, 0.80, rr)), clamp(fwidth(lv.y), 0.3, 1.0)) * 0.90);
				c = mix(c, grave, smoothstep(0.0, 0.35, gr) * smoothstep(1.0, 0.9, rr));
				n = vec3(0.0, 0.0, 1.0);
			}
		}
		float sh = 1.0;
		if (!verre) {   // ombres : relief du papier, anneau de la loupe et sa tache de lumière, compas, lunette
			float oc = 0.0;
			float j = ign(FRAGCOORD.xy + fract(T * 7.0) * 61.0);
			for (int i = 0; i < 7; i++) {
				float s = 1.5 + pow((float(i) + j) / 7.0, 1.7) * 46.0;
				oc = max(oc, (haut(q + VERS * s) - m0.r - s * 0.846) / (1.8 + s * 0.08));
			}
			sh = 1.0 - smoothstep(0.0, 0.95, oc);
			vec2 os = vec2(18.75, 15.0);
			vec2 ls = lv - os;
			float r = length(ls);
			sh *= 1.0 - 0.60 * smoothstep(7.5, 3.0, abs(r - LO.z - 4.5));
			float ca = smoothstep(LO.z + 2.0, LO.z - 3.0, r);
			vec2 cd = ls + VERS * LO.z * 0.46;
			sh *= 1.0 - 0.24 * ca;
			k += vec3(1.0, 0.9, 0.7) * soleil * ca * (exp(-dot(cd, cd) / (LO.z * LO.z * 0.030)) * 0.55 + 0.5 * smoothstep(5.0, 0.0, abs(length(ls - VERS * LO.z * 0.30) - LO.z * 0.70)) * smoothstep(-0.2, 0.9, dot(normalize(ls + 0.01), -VERS))) * c * lw * 1.5;
			float t;
			sh *= 1.0 - 0.55 * smoothstep(9.0, 4.0, seg(p - os * 1.15, LO.xy + vec2(0.8, 0.6) * (LO.z + 8.0), LO.xy + vec2(0.8, 0.6) * (LO.z + 150.0), t));
		}
		float t;
		if (DW.w > 0.0) {
			vec2 hs = DW.xy + vec2(34.0, 30.0) * (1.0 + DW.z * 0.4);
			float a = seg(p, DV.xy + 2.0, hs, t);
			float wa = mix(1.0, 4.2, t);
			float b = seg(p, DV.zw + 3.0 + DW.z * 12.0, hs, t);
			float wb = mix(1.0, 4.2, t);
			sh *= 1.0 - 0.5 * DW.w * max(smoothstep(wa + 2.4, wa - 1.0, a), smoothstep(wb + 2.4, wb - 1.0, b));
		}
		float dl = seg(p - vec2(17.0, 21.0), LU.xy, LU.zw, t);
		float rl = mix(17.0, 11.0, t);
		sh *= 1.0 - 0.62 * smoothstep(rl + 7.0, rl - 6.0, dl);
		k += c * (soleil * max(dot(n, SL), 0.0) * lw * sh * 1.72 + vec3(0.13, 0.15, 0.19) * mix(m0.a, 1.0, verre ? 0.6 : 0.0) * (0.45 + 0.55 * EN) * 1.15);
		k += soleil * step(papier, 0.5) * pow(max(dot(n, normalize(SL + vec3(0.0, 0.0, 1.0))), 0.0), 34.0) * 0.16 * lw * sh;   // la cire
		if (verre) {
			k *= mix(1.05, 0.52, pow(rr, 7.0));
			vec2 w = (lv / LO.z - vec2(-0.42, -0.44)) * mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) / vec2(0.30, 0.24);
			vec2 z = abs(w);   // la fenêtre se reflète dans le verre
			k += soleil * smoothstep(1.0, 0.86, max(z.x, z.y)) * smoothstep(0.04, 0.10, z.x) * smoothstep(0.05, 0.12, z.y) * 0.17;
			k += soleil * smoothstep(0.10, 0.0, abs(rr - 0.90)) * smoothstep(0.55, 1.0, dot(normalize(lv + 0.01), vec2(0.697, 0.717))) * 0.32;
			al = 1.0;
		}
	}
	loupe(p, lv, lr, k, al);
	lunette(p, k, al);
	if (DW.w > 0.0) { compas(p, k, al); }
	vec2 vi = (UV - 0.5) * 1.2;
	k *= (1.0 - 0.30 * dot(vi, vi)) * mix(1.0, 0.42, SO) * 1.02;
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	k = pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545)) + (ign(FRAGCOORD.xy) - 0.5) / 255.0;
	al = max(al, SO * 0.5);
	COLOR = vec4(k * al, al);
}

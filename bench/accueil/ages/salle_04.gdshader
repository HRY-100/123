shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge IV, la grande salle la nuit : la lune traverse le vitrail et colore la pierre, deux chandelles
// éclairent en rasant, la penture du bouton visé rougit. Dehors, par la rose, la ville sous l'orage.
#include "vitrail_04.gdshaderinc"

uniform sampler2D relief : filter_linear, repeat_disable;    // hauteur, grain, vitrail, creux
uniform sampler2D couleur : filter_linear, repeat_disable;
uniform sampler2D mots : filter_linear, repeat_disable;      // rouge : ferrures ; vert : mots ; bleu : titre
uniform sampler2D dehors : filter_linear, repeat_disable;
uniform sampler2D plomb0 : filter_linear, repeat_disable;    // plomb, ordre d'allumage, grisaille
uniform sampler2D plomb1 : filter_linear, repeat_disable;
uniform vec2 CAM;
uniform vec4 FD;                   // place du paysage
uniform vec4 LR;                   // place de la liste
uniform int NB = 7;                // boutons
uniform float CH[8];               // chaleur de chaque penture
uniform vec2 XF;                   // penture qui chauffe, et jusqu'où
uniform vec4 CD;                   // les deux chandelles
uniform vec2 TI;                   // leurs flammes
uniform vec4 PJ;                   // où le vitrail se projette

vec3 lueur(vec2 q) {
	return flou(uvg(q), 4.0) + vec3(0.42, 0.50, 0.62) * smoothstep(46.0, 24.0, length(q - vec2(0.0, 88.0))) * 0.9;
}

float haut(vec2 q) {
	vec3 u = textureLod(mots, q / R, 0.0).rgb;
	return mix(textureLod(relief, q / R, 0.0).r, 33.0, u.r * 0.8) + u.r * 7.0 - u.g * 2.6 - u.b * 3.4;   // le fer aplanit le bois
}

vec3 rougi(float t) { return t <= 0.02 ? vec3(0.0) : vec3(2.3 * pow(t, 1.5), 0.80 * pow(t, 2.9), 0.26 * pow(t, 5.0)); }

vec3 vitrail(vec2 q, vec2 l, vec3 lune) {
	vec2 u = uvg(l);
	vec3 i0 = textureLod(plomb0, u, 0.0).rgb;
	vec3 i1 = textureLod(plomb1, u, 0.0).rgb;
	float o0 = (1.0 - u.y) * 0.55 + i0.g * 0.45;
	float o1 = (1.0 - u.y) * 0.55 + i1.g * 0.45;
	float a0 = 1.0 - smoothstep(o0 - 0.02, o0 + 0.10, PG * 2.1);
	float a1 = smoothstep(o1, o1 + 0.10, PG * 2.1 - 1.0);
	float s = step(PG * 2.1 - 0.95, (1.0 - u.y) * 0.55 + 0.2);
	vec3 c = mix(textureLod(verre1, u, 0.0).rgb * a1, textureLod(verre0, u, 0.0).rgb * a0, s);
	float pb = mix(i1.r, i0.r, s);
	float gs = mix(i1.b * a1, i0.b * a0, s);
	c *= c * (1.0 + a1 * (1.0 - smoothstep(o1 + 0.04, o1 + 0.34, PG * 2.1 - 1.0)) * 2.6);
	c += vec3(0.05, 0.06, 0.09) * (1.0 - max(a0 * s, a1 * (1.0 - s)));
	float tringle = abs(fract(u.y * 3.0) - 0.5);
	pb = max(pb, step(0.488, tringle) * step(0.02, u.y) * step(u.y, 0.98));
	// verre soufflé : stries, bulles ; le ciel transparaît
	vec2 g = q / WI.z;
	float st = fb(vec2(g.x * 0.09, g.y * 0.5) + 7.0, 3);
	vec3 f = textureLod(dehors, clamp((q + (vec2(st, vn(g * 0.4)) - 0.5) * 9.0 - FD.xy) / FD.zw, 0.0, 1.0), 0.0).rgb;
	c *= (0.62 + 0.62 * st + 0.20 * smoothstep(0.80, 0.9, vn(g * 1.1))) * (0.55 + 1.5 * dot(f * f, vec3(0.33)));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.84);
	vec2 m = l - loc(LP);
	c *= lune * (0.70 + 1.75 * exp(-dot(m, m) / 17000.0)) * 1.18 * (1.0 - gs * 0.78);
	return mix(c, vec3(0.012, 0.013, 0.016) + vec3(0.05, 0.055, 0.06) * smoothstep(0.3, 1.0, pb) * max(0.0, 0.4 - l.y * 0.0012), smoothstep(0.25, 0.75, pb));
}

vec3 matiere(vec2 q, vec4 m, vec3 c, vec3 lune, float j) {
	float h = haut(q);
	vec2 x = vec2(1.1, 0.0);
	vec3 n = normalize(vec3(-0.4 * vec2(haut(q + x) - haut(q - x), haut(q + x.yx) - haut(q - x.yx)), 1.0));
	vec3 u = textureLod(mots, q / R, 0.0).rgb;
	float fe = smoothstep(0.12, 0.5, u.r);
	float lettre = smoothstep(0.22, 0.6, u.g);
	float titre = smoothstep(0.2, 0.7, u.b);
	float ao = m.a;
	bool porte = ro(q, PO, 3.0) < 0.0;
	float gx = fb(q * 0.23, 3);
	vec3 fer = mix(vec3(0.085, 0.087, 0.092), vec3(0.14, 0.135, 0.13), gx) * (0.85 + 0.4 * m.g);
	c = mix(c, mix(fer, vec3(0.19, 0.095, 0.05), smoothstep(0.62, 0.8, fb(q * 0.06 + 8.0, 3)) * 0.45), fe);
	if (porte) {
		ao = mix(ao, 1.0, fe);
		c *= 1.0 - 0.55 * smoothstep(0.12, 0.5, textureLod(mots, (q - vec2(2.5, 4.5)) / R, 0.0).r) * (1.0 - fe);
	}
	float rang = clamp((q.y - LR.y) / LR.w * float(NB), 0.0, float(NB) - 0.01);
	int i = int(rang);
	bool visee = floor(rang) == XF.x;
	float te = 0.0;   // chaleur du fer, bande par bande
	if (q.y > LR.y && q.y < LR.y + LR.w) {
		te = CH[i] * (visee ? smoothstep(XF.y, XF.y - 70.0, q.x) : 1.0) * (0.72 + 0.30 * vn(vec2(q.x * 0.05 - T * 0.35, q.y * 0.12 + T * 0.2)) + 0.1 * gx);
	}
	c = mix(c, vec3(0.79, 0.745, 0.65), lettre * 0.94 * (1.0 - te * 0.4));
	c = mix(c, vec3(0.74, 0.62, 0.42), titre * 0.9);
	c *= c;
	// couleurs du vitrail projetées dans la salle
	vec2 pj = (q - PJ.xy) / PJ.zw + (LP - WI.xy) / R * vec2(-0.35, -0.12) + 0.5;
	vec3 co = flou(pj, 2.6 + 1.2 * j) * 2.1 + flou(pj, 5.0) * 0.5;
	float nh = max(dot(n, normalize(vec3(0.10, -0.62, 0.70))), 0.0);
	vec3 k = c * ((vec3(0.030, 0.036, 0.052) + (porte ? vec3(0.085, 0.062, 0.042) * TI.x : vec3(0.0))) * ao * (0.4 + 0.6 * EN) + co * lune * nh * 1.5 * ao + lune * vec3(0.045, 0.055, 0.08) * max(0.4 - n.y * 0.7, 0.0) * ao);
	k += co * lune * fe * pow(nh, 14.0) * 0.35;
	for (int b = 0; b < 2; b++) {   // chandelles : lumière chaude, ombre du relief
		float fl = TI[b];
		if (fl <= 0.0) { continue; }
		vec3 D = vec3((b == 0 ? CD.xy : CD.zw) - vec2(0.0, 16.0), h + 58.0) - vec3(q, h);
		float L = max(length(D.xy), 1.0);
		float mx = min(L, 90.0);
		float oc = 0.0;
		for (int s = 0; s < 7; s++) {
			float t = (float(s) + j) / 7.0;
			float e = mx * t * t + 1.5;
			oc = max(oc, (haut(q + D.xy / L * e) - h - D.z * e / L) / (2.0 + e * 0.1));
		}
		float sh = 1.0 - smoothstep(0.02, 0.95, oc);
		float d = length(D);
		vec3 v = D / d;
		vec3 mi = normalize(v + vec3(0.0, 0.0, 1.0));
		k += vec3(1.0, 0.62, 0.33) * fl / (1.0 + d * d / (5184.0 * WI.z)) * (c * max(dot(n, v), 0.0) * sh * 3.4 * ao + c * 0.22 * ao + fe * (1.0 - te) * pow(max(dot(n, mi), 0.0), 22.0) * sh * 0.42);
	}
	k += rougi(te * (0.86 + 0.14 * n.z)) * fe * 0.20 * (1.0 - lettre);
	k += lettre * (vec3(0.62, 0.56, 0.45) * 0.34 * smoothstep(0.2, 0.9, EN) + vec3(1.5, 1.12, 0.62) * smoothstep(0.12, 0.6, te));
	k += titre * vec3(0.72, 0.60, 0.40) * (0.10 + 0.30 * TI.x);
	if (porte && fe < 0.6) {   // halo du fer rouge sur le bois
		float cy = LR.y + LR.w * (float(i) + 0.5) / float(NB);
		k += c * vec3(2.0, 0.52, 0.12) * CH[i] * exp(-abs(q.y - cy) * 0.075) * (visee ? smoothstep(XF.y + 30.0, XF.y - 50.0, q.x) : 1.0) * 1.5;
	}
	return k;
}

vec3 chandelle(vec3 k, vec2 v, float fl, float i, inout float al) {
	float cire = smoothstep(0.7, -0.7, max(abs(v.x) - 4.6, max(-v.y, v.y - 34.0)));
	float bobeche = smoothstep(0.7, -0.7, max(abs(v.x) - 11.0, abs(v.y - 35.0) - 2.4));
	float bras = smoothstep(0.8, -0.8, max(abs(v.x) - 1.9, abs(v.y - 48.0) - 12.0));
	float anneau = smoothstep(1.0, -1.0, abs(length(v - vec2(0.0, 60.0)) - 6.0) - 1.7);
	float fer = max(max(bobeche, bras), anneau);
	k = mix(k, vec3(0.02, 0.02, 0.022) + vec3(0.12, 0.065, 0.03) * fl * smoothstep(3.0, -9.0, v.x) * 0.8, fer);
	vec3 ce = vec3(0.50, 0.40, 0.26) * (0.12 + 1.15 * fl * exp(-max(v.y, 0.0) * 0.055)) * (1.0 - 0.35 * abs(v.x) / 4.6);
	k = mix(k, ce + vec3(1.0, 0.42, 0.12) * fl * exp(-max(v.y, 0.0) * 0.16) * 0.9, cire);
	float w = (vn(vec2(T * 3.1 + i * 9.0, v.y * 0.09)) - 0.5) * -v.y * 0.26 + sin(T * 7.0 + i) * 0.015 * -v.y;
	float u = (-v.y - 1.0) / (25.0 * (0.82 + 0.18 * fl));
	float wi = 5.2 * sqrt(clamp(u * 4.0, 0.0, 1.0)) * pow(clamp(1.0 - u, 0.0, 1.0), 0.85);
	float s = smoothstep(wi + 0.9, wi * 0.25, abs(v.x + w)) * step(0.0, u) * step(u, 1.0) * step(0.02, fl);
	k += mix(vec3(1.6, 0.55, 0.12), vec3(2.4, 1.75, 0.85), s) * s * smoothstep(-0.05, 0.25, u) * fl * 1.15 + vec3(0.12, 0.2, 0.55) * s * smoothstep(0.22, 0.0, u) * fl;
	vec2 c = v + vec2(0.0, 13.0);
	al = max(al, max(max(cire, fer), s));
	return k + vec3(1.0, 0.48, 0.16) * fl * exp(-dot(c, c) / 520.0) * 0.20;
}

void fragment() {
	vec2 p = UV * R;
	float j = ign(FRAGCOORD.xy + fract(T * 7.0) * 61.0);
	vec2 q = clamp(p - CAM * (textureLod(relief, UV, 0.0).r - 58.0) / 50.0, vec2(1.0), R - 1.0);
	vec4 m = textureLod(relief, q / R, 0.0);
	vec4 ca = textureLod(couleur, q / R, 0.0);
	vec3 lune = vec3(0.62, 0.74, 1.0) * EN;
	vec3 k = vec3(0.0);
	float al = ca.a;
	if (m.b > 0.95) {
		k = vitrail(q, loc(q), lune);
		al = 1.0;
	} else if (al > 0.004) {
		k = matiere(q, m, ca.rgb, lune, j);
	}
	// rayons colorés dans l'air
	vec3 b = vec3(0.0);
	vec2 d = LP - p;
	for (int i = 0; i < 18; i++) {
		float t = (float(i) + j) / 18.0;
		b += lueur(loc(p + d * t * 0.92)) * (1.0 - t * 0.55);
	}
	b /= 18.0;
	float du = 0.62 + 0.76 * vn(vec2(dot(p, normalize(vec2(-d.y, d.x) + 0.001)) * 0.014 + T * 0.04, length(d) * 0.006 - T * 0.05));
	k += b * lune * du * 0.92 * (m.b > 0.5 ? 0.35 : 1.0) * mix(1.0, 0.55, smoothstep(PO.y - PO.w - 30.0, PO.y, p.y) * step(abs(p.x - PO.x), PO.z + 20.0));
	al = max(al, min(0.5, max(max(b.r, b.g), b.b) * 0.6));
	k = chandelle(k, (p - CD.xy) / WI.z, TI.x, 0.0, al);
	k = chandelle(k, (p - CD.zw) / WI.z, TI.y, 1.0, al);
	vec2 vi = (UV - 0.5) * 1.25;
	k *= (1.0 - 0.36 * dot(vi, vi)) * 1.12;
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	k = pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
	vec3 fond = textureLod(dehors, clamp((p - FD.xy) / FD.zw, 0.0, 1.0), 0.0).rgb;
	COLOR = vec4(mix(fond, k, al) + (ign(FRAGCOORD.xy) - 0.5) / 255.0, 1.0);
}

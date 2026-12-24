shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Le mur de l'Âge II, calculé une fois : gradins de brique crue, enduit de paille par plaques,
// tablette d'argile en coussin sous le menu. sortie 0 : hauteur, ombre des creux, humidité ;
// sortie 1 : couleur et découpe. Places données dans une image de 900 de haut.
#include "commun.gdshaderinc"

uniform int sortie = 0;
uniform vec2 R;
uniform float S;
uniform vec3 MU;                   // hauts du mur : à gauche, au milieu, en bas
uniform vec2 MX;                   // bords droits des deux gradins
uniform vec4 TA;                   // tablette : centre, demi-côtés
uniform vec4 TI;                   // enduit sous le titre : coin, étendue
uniform vec4 TJ;                   // enduit sous la ligne du bas

float boite(vec2 p, vec4 r, float k) {
	vec2 d = abs(p - r.xy) - r.zw + k;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - k;
}

float paille(vec2 p, float c, float s) {
	vec2 i = floor(p / c);
	vec2 f = fract(p / c) - 0.5;
	float a = h2(i + s) * 3.14;
	vec2 d = f - (vec2(h2(i + s + 9.0), h2(i + s + 21.0)) - 0.5) * 0.5;
	vec2 u = vec2(cos(a), sin(a));
	return step(0.52, h2(i + s + 40.0)) * smoothstep(0.36, 0.30, abs(dot(d, u))) * smoothstep(1.1 / c, 0.35 / c, abs(dot(d, vec2(-u.y, u.x))));
}

float plaque(vec2 p, vec4 r) {
	vec2 z = smoothstep(r.xy - 26.0, r.xy + 2.0, p) * (1.0 - smoothstep(r.xy + r.zw - 2.0, r.xy + r.zw + 26.0, p));
	return z.x * z.y;
}

void fragment() {
	vec2 p = UV * R;
	float k = S / 400.0;
	vec2 q = p / S * 3.2 + 5.0;
	float er = fb(q * 2.2, 4);
	float gr = fb(p * 0.32, 3);
	float g2 = vn(p * 0.9);
	// Rangs de briques décalés, joints creusés.
	vec2 bs = vec2(74.0, 27.0) * k;
	float ry = floor(p.y / bs.y);
	float ox = mod(ry, 2.0) * 0.5 * bs.x + (h2(vec2(ry, 3.0)) - 0.5) * 7.0 * k;
	vec2 bi = vec2(floor((p.x + ox) / bs.x), ry);
	vec2 bf = vec2(p.x + ox, p.y) - (bi + 0.5) * bs;
	vec2 bd = bs * 0.5 - 1.7 * k - abs(bf + (vn(p * 0.11) - 0.5) * 2.4);
	float b1 = h2(bi);
	float b2 = h2(bi + 31.0);
	float br = smoothstep(-0.6, 3.4 * k, min(bd.x, bd.y));
	float mh = 18.0 + br * (11.0 + 5.0 * b1) + br * dot(bf / bs, vec2(b2 - 0.5, b1 - 0.5)) * 7.0 + 7.0 * (er - 0.5) + 2.0 * gr + 0.8 * g2;
	mh -= 6.0 * smoothstep(0.62, 0.80, fb(q * 4.6 + 20.0, 3)) * br;
	// Enduit par plaques, partout où il y a du texte.
	float bord = (er - 0.5) * 30.0;
	float pl = max(smoothstep(0.515, 0.575, fb(q * 0.95 + 77.0, 4) + (er - 0.5) * 0.12), max(plaque(p + bord, TI), plaque(p + bord, TJ)));
	mh = mix(mh, 36.0 + 7.0 * (fb(q * 1.4 + 3.0, 3) - 0.5) + 1.7 * gr + 0.77 * sin(p.y * 0.21 + er * 9.0), pl);
	float pa = max(paille(p, 13.0, 1.0), paille(p + 5.0, 17.0, 60.0)) * (1.0 - 0.4 * br);
	mh += pa * 1.3;
	vec3 c = mix(vec3(0.60, 0.46, 0.32), vec3(0.47, 0.35, 0.24), b1) * (0.86 + 0.3 * b2);
	c = mix(vec3(0.43, 0.34, 0.25), c, br);
	c = mix(c, vec3(0.69, 0.57, 0.42) * (0.88 + 0.24 * er), pl);
	c = mix(c, vec3(0.83, 0.70, 0.44), pa * 0.8) * (0.8 + 0.36 * gr);
	br = mix(br, 1.0, pl);
	// Le haut du mur, en gradins usés.
	float d = min(min(max(MU.x - p.y, p.x - MX.x), max(MU.y - p.y, p.x - MX.y)), MU.z - p.y) + (fb(p / S * 22.0, 4) - 0.5) * 9.0 * k;
	float al = smoothstep(0.8, -0.8, d);
	mh -= 15.0 * exp(min(d, 0.0) / 5.0);
	c = mix(c, vec3(0.74, 0.63, 0.48), exp(min(d, 0.0) / 7.0) * 0.5);
	float ao = mix(0.62, 1.0, br) * (0.8 + 0.3 * er);
	// La tablette d'argile fine.
	float s = boite(p, TA, 20.0 * k) + (fb(p / S * 8.0 + 40.0, 3) - 0.5) * 7.0 * k;
	float t = smoothstep(0.9, -0.9, s);
	ao *= 1.0 - 0.55 * exp(-max(s, 0.0) / 15.0) * (1.0 - t);
	float fi = fb(vec2(p.x * 0.018, p.y * 0.13) + er, 4);
	float em = smoothstep(0.56, 0.80, fb(q * 2.6 + 12.0, 3));
	float th = 46.0 + 30.0 * (1.0 - exp(min(s, 0.0) / 11.0)) + 5.0 * fi + 1.1 * gr + 0.5 * g2 - 2.2 * em - 3.0 * smoothstep(0.76, 0.90, vn(p * 0.1 + 8.0)) * smoothstep(0.6, 0.8, vn(p * 0.31));
	vec3 a = mix(vec3(0.735, 0.585, 0.425), vec3(0.655, 0.505, 0.36), fb(q * 1.2 + 9.0, 4)) * (0.86 + 0.2 * fi + 0.1 * gr);
	a = mix(a, vec3(0.60, 0.45, 0.325), em * 0.45);
	a = mix(a, vec3(0.80, 0.67, 0.51), exp(min(s, 0.0) / 6.0) * 0.35);
	a = mix(a, vec3(0.80, 0.66, 0.42), paille(p + 3.0, 31.0, 90.0) * 0.5);
	al = max(al, t);
	COLOR = sortie == 0 ? vec4(mix(mh, th, t) / 100.0, mix(ao, 0.93, t), mix(0.0, 0.12 + 0.25 * em, t), 1.0) : vec4(mix(c, a, t), al);
}

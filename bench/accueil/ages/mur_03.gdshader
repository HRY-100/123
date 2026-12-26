shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge III : le mur de marbre à gauche de la nef, au soleil rasant. Le titre et les mots y sont
// creusés ; le choix est une bande de porphyre à lettres d'or. Places dans une image de 900 de haut.
#include "marbre_03.gdshaderinc"

uniform sampler2D mots : filter_linear, repeat_disable;   // rouge : le titre ; vert : les mots
uniform vec2 R;                    // l'écran
uniform float MUR;                 // largeur du mur
uniform vec4 S0;                   // mot choisi avant, et maintenant
uniform vec4 S1;
uniform vec3 LI;                   // feuilles de lierre de chaque côté du choix
uniform vec3 SO;                   // vers le soleil
uniform vec3 SU;                   // sa lumière
uniform float Q = 1.0;              // passage d'un choix à l'autre
uniform float EN = 1.0;             // l'aube : les lettres se gravent
uniform float T;

float relief(vec2 q) {
	float d = MUR - q.x;
	float h = d < 4.0 ? 11.0 : (d < 14.0 ? mix(10.0, 3.0, smoothstep(4.0, 14.0, d) * (0.7 + 0.3 * sin((d - 4.0) * 0.31))) : (d < 18.0 ? 4.0 : 0.0));
	h -= smoothstep(26.0, 25.0, d) * smoothstep(22.0, 23.0, d) * 1.5;
	vec2 u = textureLod(mots, q / R, 0.0).rg;
	return h - (u.r * 4.2 + u.g * 2.3) * smoothstep(0.0, 0.18, EN * 1.25 - q.y / R.y * 0.9);
}

float bande(vec2 q, vec4 s, float f) {
	vec2 a = smoothstep(s.xy - f, s.xy + f, q) * (1.0 - smoothstep(s.xy + s.zw - f, s.xy + s.zw + f, q));
	return a.x * a.y;
}

float lierre(vec2 q, vec2 c, float s) {
	q -= c;
	q.x *= s;
	return smoothstep(0.7, -0.7, max(abs(q.y) * 0.866 + q.x * 0.5 - 2.6, -q.x - 2.8));
}

void fragment() {
	vec2 p = UV * vec2(MUR, R.y);
	float j = ign(FRAGCOORD.xy);
	float h = relief(p);
	vec2 x = vec2(1.0, 0.0);
	vec3 n = normalize(vec3(-0.475 * vec2(relief(p + x) - relief(p - x), relief(p + x.yx) - relief(p - x.yx)), 1.0));
	vec3 L = normalize(vec3(-0.80 + SO.z * 0.5, -0.42, 0.46));
	float oc = 0.0;
	for (int i = 0; i < 7; i++) {
		float s = 1.2 + float(i) * (1.6 + j * 0.5);
		oc = max(oc, (relief(p + normalize(L.xy) * s) - h - s * L.z / length(L.xy)) / (1.0 + s * 0.12));
	}
	float sh = 1.0 - smoothstep(0.0, 0.9, oc);
	vec3 c = marbre(p / 105.0, 11.0) * (0.93 + 0.14 * vn(p * 0.9));
	c = mix(c, c * vec3(0.70, 0.62, 0.52), smoothstep(0.55, 0.85, fb(vec2(p.x * 0.05, p.y * 0.012) + 3.0, 4)) * 0.35);
	vec2 u = textureLod(mots, p / R, 0.0).rg;
	float qe = Q * Q * (3.0 - 2.0 * Q);
	vec4 se = mix(S0, S1, qe);
	float ra = bande(p + vec2((p.y - se.y - se.w * 0.5) * 0.55, 0.0), se + vec4(-26.0, -5.0, 52.0, 10.0), 13.0) * (0.80 + 0.20 * smoothstep(0.2, 0.7, vn(vec2(p.x * 0.018 - T * 0.10, 3.0))));
	float pg = clamp((qe * 1.35 - (p.x - S1.x) / S1.z) * 4.0, 0.0, 1.0);
	float le = smoothstep(0.24, 0.56, u.g);
	float ti = smoothstep(0.18, 0.62, u.r);
	float fe = max(lierre(p, LI.xy, 1.0), lierre(p, LI.zy, -1.0));
	c *= c;
	// La bande de porphyre et son filet d'or.
	vec4 bd = se + vec4(-24.0, -4.0, 48.0, 8.0);
	float po = bande(p, bd, 0.8);
	float filet = po * (1.0 - bande(p, bd + vec4(3.0, 3.0, -6.0, -6.0), 0.7));
	float on = bande(p, bd, 1.0);
	vec3 pr = mix(vec3(0.050, 0.011, 0.014), vec3(0.095, 0.022, 0.024), fb(p * 0.06, 3));
	pr = mix(pr, vec3(0.25, 0.13, 0.11), smoothstep(0.66, 0.74, vn(p * 0.75)) * smoothstep(0.48, 0.62, fb(p * 0.42, 3)) * 0.42 * (1.0 - le));
	c = mix(c, vec3(0.085, 0.017, 0.012), le * (1.0 - po) * 0.95);
	c = mix(c, pr, po);
	float or = max(max(max(le * on, ti * 0.92), fe), filet * 0.85);
	float li = 0.34 + 0.95 * ra;
	vec3 k = c * (vec3(0.125, 0.135, 0.165) * 1.5 + SU * max(dot(n, L), 0.0) * sh * 2.35 * mix(li, 1.05, po));
	k += po * SU * (0.030 * smoothstep(0.35, 0.75, vn(vec2(p.x * 0.013 + p.y * 0.03 - T * 0.16, p.y * 0.02))) + 0.012) * (1.0 - or);
	float ba = dot(reflect(vec3(0.0, 0.0, -1.0), n), vec3(-0.6, -0.55, 0.55));
	vec3 go = vec3(1.0, 0.70, 0.30) * (0.16 + 0.55 * smoothstep(-0.1, 0.8, ba) + 1.9 * pow(max(ba, 0.0), 14.0)) * (SU * (0.35 + max(li - 0.2, on)) + 0.05);
	go += vec3(1.0, 0.85, 0.55) * pow(0.5 + 0.5 * sin((p.x + p.y * 0.5) * 0.032 - T * 1.35), 36.0) * 0.75 * EN;
	go += vec3(1.0, 0.55, 0.18) * smoothstep(0.25, 0.0, abs(pg - 0.5) - 0.3) * le * (1.0 - step(0.999, qe)) * 1.6;
	go = mix(go, max(go, vec3(0.80, 0.53, 0.21) * (SU * 0.75 + 0.12)), le * on);
	go = mix(go, go * 0.26 + vec3(0.012, 0.006, 0.003), ti * (1.0 - po) * (1.0 - fe));
	k = mix(k, go, or * 0.96 * smoothstep(0.1, 0.6, EN));
	k *= mix(0.72, 1.0, smoothstep(0.0, 1.5, MUR - p.x));
	vec2 vi = (p / R - 0.5) * 1.2;
	COLOR = vec4(ton(k * (1.0 - 0.30 * dot(vi, vi)) * 1.02) + (j - 0.5) / 255.0, 1.0);
}

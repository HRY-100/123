shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge V, calculé une fois : la table de noyer ciré et la feuille du cartographe, avec ses plis, ses
// coins qui gondolent et son bord barbé. Sortie 0 : hauteur, grain, papier, creux. Sortie 1 : couleur, table.
#include "table_05.gdshaderinc"

uniform int sortie = 0;

void fragment() {
	vec2 p = UV * R;
	const float k = 1.8;
	vec2 w = p / k;
	float planche = floor(w.x / 118.0);
	float fx = fract(w.x / 118.0);
	float veine = fb(vec2(w.x * 0.014 + planche * 7.0, w.y * 0.0035), 4);
	float fil = fb(vec2(w.x * 0.5, w.y * 0.012) + planche * 31.0, 4);
	float cerne = sin(w.x * 0.17 + veine * 26.0 + planche * 2.0);
	vec3 c = mix(vec3(0.265, 0.165, 0.10), vec3(0.135, 0.080, 0.050), fil * 0.6 + 0.25 * cerne * fil + 0.25 * veine);
	float joint = smoothstep(0.0, 0.012, min(fx, 1.0 - fx));
	c *= (0.85 + 0.3 * h2(vec2(planche, 3.0))) * mix(0.35, 1.0, joint);
	float h = 20.0 + 1.6 * fil + 0.6 * cerne * fil - 3.0 * (1.0 - joint);
	float papier = 0.0;
	float creux = 1.0;
	float d = p.x - BT;
	float table = smoothstep(-0.7, 0.7, d);
	h -= 9.0 * exp(-max(d, 0.0) / 3.5);
	c = mix(c, c * 1.5 + 0.04, exp(-max(d - 1.0, 0.0) / 3.0) * 0.6);
	vec2 q = p - MA.xy;
	float s = boite(q, MA.zw) + (fb(p * 0.11, 3) - 0.5) * 3.6 + (vn(p * 0.55) - 0.5) * 1.1;
	vec2 u = q / MA.zw;
	float coins = 0.0;
	const vec2 COIN[4] = { vec2(54.0, 14.0), vec2(74.0, 20.0), vec2(92.0, 34.0), vec2(64.0, 14.0) };   // rayon, hauteur
	for (int i = 0; i < 4; i++) {
		vec2 e = vec2(i % 2 == 0 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0);
		coins += pow(max(0.0, 1.0 - length(q - e * MA.zw) / COIN[i].x / k), 2.0) * COIN[i].y;
	}
	float plis = 0.0;
	float ombre = 0.0;
	for (int i = 0; i < 2; i++) {
		float a = abs(u.x - (i == 0 ? -0.36 : 0.33)) * MA.z;
		plis += (i == 1 ? -3.4 : 3.4) * exp(-a / 9.0);
		ombre += exp(-a / 1.7);
	}
	for (int i = 0; i < 3; i++) {
		float a = abs(u.y + 0.52 - float(i) * 0.52) * MA.w;
		plis += (i == 1 ? 3.0 : -3.0) * exp(-a / 9.0);
		ombre += exp(-a / 1.7);
	}
	creux *= 1.0 - 0.62 * exp(-max(s, 0.0) / (9.0 + coins * 0.5));
	if (s < 1.5) {
		float t = smoothstep(0.8, -0.8, s);
		float g;
		vec3 v = verge(p, g);
		v = mix(v, vec3(0.70, 0.575, 0.40), smoothstep(26.0, 0.0, -s) * 0.30);
		v = mix(v, vec3(0.64, 0.50, 0.33), smoothstep(0.60, 0.82, fb(p * 0.012 + 30.0, 4)) * 0.38);
		float ta = length(q - MA.zw * vec2(0.30, 0.52)) - 34.0 * k;   // le rond d'un gobelet
		v = mix(v, vec3(0.60, 0.44, 0.27), (exp(-abs(ta) / 1.6) * 0.5 + smoothstep(3.0, -6.0, ta) * 0.10) * (0.6 + 0.6 * vn(p * 0.05)));
		c = mix(c, v * (1.0 - 0.16 * min(ombre, 1.0)), t);
		h = mix(h, 31.0 + coins + plis + 7.2 * (fb(p * 0.017 + 5.0, 3) - 0.5) + 0.9 * g, t);
		papier = t;
		creux = mix(creux, 1.0 - 0.10 * min(ombre, 1.0), t);
	}
	COLOR = sortie == 0 ? vec4(h, fil, papier, creux) : vec4(c, table);
}

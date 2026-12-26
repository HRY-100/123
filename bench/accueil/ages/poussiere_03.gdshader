shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Âge III : poussière dorée là où le soleil passe entre les colonnes, et feuilles que le vent pousse
// sur le dallage. Un carré par grain ; les FEUILLES premiers sont des feuilles.
#include "nef.gdshaderinc"

const int FEUILLES = 14;
uniform vec3 V;
uniform vec3 SO;
uniform vec3 CA;
uniform float MUR;
uniform float T;
uniform float EN = 1.0;
varying vec4 teinte;
varying vec2 tour;

float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	float i = float(INSTANCE_ID);
	bool feuille = INSTANCE_ID < FEUILLES;
	vec3 P = vec3((h(i + 1.0) - 0.5) * 7.2 + sin(T * 0.21 + i) * 0.5, mod(h(i + 2.0) * 7.0 + (h(i + 4.0) - 0.62) * T * 0.16, 7.0) - HE, 3.0 + 17.0 * h(i) + cos(T * 0.17 + i * 1.7) * 0.4);
	float a = 0.0;
	float s;
	tour = vec2(1.0, 0.0);
	if (feuille) {
		float t = T * (0.10 + 0.06 * h(i)) + h(i + 3.0);
		float u = fract(t);
		P = vec3(mix(-3.6, 3.6, u) + sin(T * 0.9 + i) * 0.3, -HE + 0.06 + 0.85 * abs(sin(T * (1.1 + h(i + 6.0)) + i * 3.0)) * pow(h(i + floor(t)), 2.0), 3.6 + 9.0 * h(i + floor(t) * 7.0));
		a = 0.85 * smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.9, u);
		float r = T * (1.5 + h(i + 5.0) * 2.0) + i;
		tour = vec2(cos(r), sin(r));
	}
	vec3 d = P - CA;
	vec2 q = V.xy + vec2(d.x, -d.y) / d.z * V.z;
	float l = 1.0 - omb(P, SO);
	if (feuille) {
		s = V.z * 0.055 / d.z;
		teinte = vec4(mix(vec3(0.30, 0.33, 0.17), vec3(0.50, 0.36, 0.14), h(i + 8.0)) * (0.35 + 0.95 * l), a);
	} else {
		s = (0.5 + h(i + 9.0)) * V.z * 0.011 / d.z + 0.35;
		teinte = vec4(1.0, 0.82, 0.58, l * (0.16 + 0.6 * h(i + 7.0)) * (0.45 + 0.55 * sin(T * (0.5 + h(i + 5.0)) + i)));
	}
	teinte.a *= EN * step(MUR + 2.0, q.x);
	VERTEX = q + (UV - 0.5) * 2.0 * max(1.0, s);
	tour = feuille ? tour : vec2(0.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	bool feuille = dot(tour, tour) > 0.5;
	if (feuille) { q = vec2(tour.x * q.x - tour.y * q.y, (tour.y * q.x + tour.x * q.y) * 3.2); }
	float a = smoothstep(1.0, feuille ? 0.8 : 0.05, length(q)) * teinte.a;
	COLOR = vec4(teinte.rgb * a, feuille ? a : a * 0.35);
}

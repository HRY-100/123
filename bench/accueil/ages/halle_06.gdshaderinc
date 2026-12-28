// Âge VI : ce que partagent la halle calculée une fois et la machine à vapeur qui y tourne.
// Longueurs dans une image de 900 de haut ; la machine a sa propre unité, ES fois plus grande.
#define BRUIT_IMAGE
#include "commun.gdshaderinc"

uniform vec2 R;                    // taille de l'écran
uniform vec2 PV;                   // pivot du balancier
uniform float ES;
uniform float TI;                  // bas de l'entablement
uniform vec4 WN;                   // verrière : milieu, demi-côtés
uniform vec4 TL;                   // transmetteur d'ordres : milieu, rayon
uniform vec4 VA;                   // robinet : milieu, rayon

const vec3 FER = vec3(0.020, 0.022, 0.023);
const vec3 VERT = vec3(0.011, 0.036, 0.026);
const vec3 LAITON = vec3(0.66, 0.41, 0.15);

float boite(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float seg(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 e = b - a;
	t = clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0);
	return length(p - a - e * t);
}

// Épaisseur d'une pièce ronde de rayon r, à x de son axe.
float rond(float x, float r) { return sqrt(max(0.0, r * r - x * x)); }

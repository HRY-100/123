// Âge VII : ce que partagent le poste de commandement calculé une fois et sa lumière, refaite à chaque image.
// Longueurs dans une image de 900 de haut ; K : l'échelle des détails.
#define BRUIT_IMAGE
#include "commun.gdshaderinc"

uniform vec2 R;                    // taille de l'écran
uniform float K;
uniform float TI;                  // bas du bandeau du titre
uniform float YT;                  // bord de la table
uniform vec4 EM;                   // embrasure : milieu, demi-côtés
uniform vec4 RA;                   // le poste de radio
uniform vec4 VE;                   // cadran de verre
uniform vec4 OE;                   // œil magique : milieu, rayon
uniform vec4 TU;                   // fenêtre des lampes
uniform vec4 HA;                   // haut-parleur
uniform vec4 IN;                   // étiquette sous celluloïd

float boite(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float seg(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 e = b - a;
	t = clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0);
	return length(p - a - e * t);
}

mat2 tourner(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }

// Âge V : ce que partagent la table du cartographe calculée une fois et sa lumière.
#include "commun.gdshaderinc"

uniform vec2 R;                    // taille de l'écran, dans une image de 900 de haut
uniform vec4 MA;                   // la feuille : milieu, demi-côtés
uniform float BT;                  // bord gauche de la table ; avant, la fenêtre donne sur le port

float boite(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Papier vergé : trame serrée et pontuseaux.
vec3 verge(vec2 u, out float g) {
	float f = fb(u * 0.022, 4);
	float b = fb(u * 0.5, 3);
	float v = 0.5 + 0.5 * sin(u.y * 2.05);
	float p = smoothstep(0.86, 1.0, 0.5 + 0.5 * sin(u.x * 0.232));
	g = b * 0.7 + v * 0.16 + p * 0.14;
	return mix(vec3(0.90, 0.855, 0.745), vec3(0.825, 0.765, 0.635), f) * (0.90 + 0.13 * b + 0.025 * v - 0.035 * p);
}

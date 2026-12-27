// Âge IV, la grande salle : fenêtre gothique et porte de chêne. Places dans une image de 900 de haut.
#include "commun.gdshaderinc"

uniform vec2 R;                    // l'écran
uniform vec3 WI;                   // fenêtre : milieu, haut, échelle
uniform vec4 PO;                   // porte : milieu, demi-côtés

vec2 loc(vec2 p) { return (p - WI.xy) / WI.z; }

float ro(vec2 p, vec4 r, float k) {
	vec2 d = abs(p - r.xy) - r.zw + k;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - k;
}

// Âge IV : le vitrail, l'ancien et le nouveau, et la lumière qu'il laisse dans la salle.
#include "salle_04.gdshaderinc"

uniform sampler2D verre0 : filter_linear_mipmap, repeat_disable;
uniform sampler2D verre1 : filter_linear_mipmap, repeat_disable;
uniform float PG = 1.0;            // passage de l'ancien vitrail au nouveau, de bas en haut
uniform float EN = 1.0;            // la lune se lève
uniform float T;
uniform vec2 LP;                   // d'où vient la lumière

vec2 uvg(vec2 q) { return vec2(q.x / 250.0 + 0.5, (q.y - 255.0) / 208.0 + 0.5); }

// Lumière moyenne qui sort du verre autour de u.
vec3 flou(vec2 u, float l) {
	vec2 e = smoothstep(vec2(-0.02), vec2(0.03), u) * (1.0 - smoothstep(vec2(0.97), vec2(1.02), u));
	if (e.x * e.y <= 0.0) { return vec3(0.0); }
	float f = PG * 1.9 - (1.0 - u.y) * 0.9;
	vec3 c = mix(textureLod(verre0, u, l).rgb, textureLod(verre1, u, l).rgb, smoothstep(0.0, 1.0, f));
	return c * c * e.x * e.y * (1.0 - 0.75 * exp(-pow((f - 0.5) * 5.0, 2.0)) * step(PG, 0.999));
}

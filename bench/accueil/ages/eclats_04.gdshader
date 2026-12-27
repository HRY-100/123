shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Âge IV : étincelles du fer frappé (GERBES gerbes de PAR), puis poussière dans la lumière du vitrail.
#include "vitrail_04.gdshaderinc"

const int GERBES = 4;
const int PAR = 72;
uniform vec4 GE[4];                // chaque gerbe : place, âge en secondes, hasard
varying vec4 teinte;
varying vec2 fil;

void vertex() {
	float i = float(INSTANCE_ID);
	vec2 q;
	float s;
	fil = vec2(0.0);
	if (INSTANCE_ID < GERBES * PAR) {
		vec4 g = GE[INSTANCE_ID / PAR];
		i = float(INSTANCE_ID % PAR) + g.w * 13.7;
		float a = -1.5708 + (h1(i + 3.0) - 0.5) * 3.6;
		float f = exp(-g.z * 2.4);
		vec2 w = vec2(cos(a), sin(a)) * (70.0 + 330.0 * h1(i + 4.0) * h1(i + 4.0)) * 1.5;
		float vie = 0.35 + h1(i + 5.0) * 0.7;
		q = g.xy + (vec2(h1(i + 1.0), h1(i + 2.0)) - 0.5) * vec2(10.0, 8.0) + w * (1.0 - f) / 2.4 + vec2(0.0, 310.0 * g.z * g.z);
		fil = normalize(w * f + vec2(0.0, 620.0 * g.z) + 0.001);
		s = 3.5 + 3.0 * h1(i + 8.0);
		teinte = vec4(mix(vec3(1.0, 0.86, 0.55), vec3(1.0, 0.38, 0.08), clamp(g.z / vie, 0.0, 1.0)), smoothstep(vie, vie * 0.5, g.z) * step(0.0, g.z) * (0.5 + 0.5 * h1(i + 6.0)));
	} else {
		vec2 v = vec2(h1(i) - 0.5, h1(i + 9.0) - 0.62) * vec2(9.0, 8.0);
		q = fract(vec2(h1(i + 1.0), h1(i + 2.0)) + (v * T + vec2(sin(T * 0.31 + i), cos(T * 0.23 + i * 2.0)) * 15.0) / R) * R;
		vec3 g = vec3(0.0);
		for (int n = 1; n < 6; n++) { g = max(g, flou(uvg(loc(q + (LP - q) * float(n) * 0.17)), 5.0)); }
		s = 0.8 + 1.6 * h1(i + 8.0);
		teinte = vec4(sqrt(g) * 1.2 + 0.05, (max(max(g.r, g.g), g.b) * 1.2 + 0.04) * (0.3 + 0.7 * pow(sin(T * (0.5 + h1(i + 5.0)) + i), 2.0)) * EN);
	}
	VERTEX = q + (UV - 0.5) * 2.0 * s;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	bool etincelle = dot(fil, fil) > 0.5;
	float a = etincelle ? smoothstep(1.0, 0.2, length(vec2(dot(q, fil) * 1.05, dot(q, vec2(-fil.y, fil.x)) * 5.5))) : smoothstep(1.0, 0.1, length(q));
	a *= teinte.a;
	COLOR = vec4(teinte.rgb * a, 0.0);
}

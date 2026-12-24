shader_type canvas_item;
render_mode unshaded;
// Le mur de l'Âge II à chaque image : soleil rasant qui suit la souris, ombres du relief et de
// palmes, menu écrit au calame ; le choix est un registre d'argile mouillée aux lettres de plâtre.
#include "commun.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
uniform sampler2D couleur : filter_linear, repeat_disable;
uniform sampler2D mots : filter_linear, repeat_disable;     // rouge : le titre ; vert : les mots
uniform sampler2D palmes : filter_linear, repeat_enable;
uniform vec2 R;
uniform vec3 soleil;
uniform float T;
uniform float jour = 1.0;          // le soleil se lève
uniform vec4 choix;
uniform vec4 choix_avant;
uniform float passage = 1.0;

float registre(vec2 q, vec4 s, float f) {
	vec2 a = smoothstep(s.xy - f, s.xy + f, q) * (1.0 - smoothstep(s.xy + s.zw - f, s.xy + s.zw + f, q));
	return a.x * a.y;
}

float haut(vec2 q, float l) {
	vec2 u = q / R;
	vec4 m = textureLod(mots, u, 0.0);
	float on = max(registre(q, choix, 3.0) * passage, registre(q, choix_avant, 3.0) * (1.0 - passage));
	return textureLod(relief, u, l).r * 100.0 - m.r * 4.6 - m.g * 3.4 * (1.0 - on) - 6.0 * on;
}

void fragment() {
	vec2 p = UV * R;
	vec4 ca = textureLod(couleur, UV, 0.0);
	if (ca.a < 0.004) { discard; }
	vec4 m = textureLod(relief, UV, 0.0);
	vec4 t = textureLod(mots, UV, 0.0);
	float h = haut(p, 0.0);
	vec2 x = vec2(1.0, 0.0);
	vec2 y = vec2(0.0, 1.0);
	vec2 g = 0.36 * vec2(haut(p + x, 0.0) - haut(p - x, 0.0), haut(p + y, 0.0) - haut(p - y, 0.0)) + 0.045 * vec2(haut(p + 3.5 * x, 1.0) - haut(p - 3.5 * x, 1.0), haut(p + 3.5 * y, 1.0) - haut(p - 3.5 * y, 1.0));
	vec3 n = normalize(vec3(-g * 0.78, 1.0));
	float on = max(registre(p, choix, 2.0) * passage, registre(p, choix_avant, 2.0) * (1.0 - passage));
	vec3 c = mix(ca.rgb, ca.rgb * vec3(0.50, 0.44, 0.40), on);
	float mouille = mix(m.b, 0.85, on);
	c = mix(c, mix(vec3(0.13, 0.075, 0.045), vec3(1.25, 1.18, 1.05), on), smoothstep(0.2, 0.7, t.g) * 0.94);
	c = mix(c, c * 0.36, smoothstep(0.3, 0.9, t.r) * 0.8);
	c = c * c * (1.0 - 0.22 * mouille);
	vec2 v = normalize(soleil.xy);
	float pente = soleil.z / length(soleil.xy);
	float loin = min(150.0, 95.0 / pente);
	float cache = 0.0;
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	for (int i = 0; i < 10; i++) {
		float r = (float(i) + j) / 10.0;
		float s = loin * r * r + 1.4;
		cache = max(cache, (haut(p + v * s, 1.0) - h - pente * s) / (1.6 + s * 0.07));
	}
	float vu = 1.0 - smoothstep(0.03, 0.9, cache);
	vec2 b = p / R.y * 1.05 + vec2(sin(T * 0.42) * 0.018 + sin(T * 1.1 + p.y * 0.006) * 0.006, cos(T * 0.37) * 0.012);
	vu *= 1.0 - textureLod(palmes, b * vec2(0.58, 0.64) + vec2(0.05, 0.0), 0.0).r * mix(0.58, 0.20, on);
	float nl = max(dot(n, soleil), 0.0);
	float eclat = pow(max(dot(n, normalize(soleil + vec3(0.0, 0.0, 1.0))), 0.0), mix(12.0, 90.0, mouille)) * (0.03 + 0.62 * mouille * mouille);
	vec3 so = mix(vec3(1.0, 0.55, 0.28), vec3(1.0, 0.93, 0.80), smoothstep(0.25, 1.0, jour)) * mix(0.25, 1.0, jour);
	float ao = m.g * (1.0 - 0.22 * smoothstep(0.0, 7.0, cache));
	vec3 k = c * (so * nl * vu * 1.55 + mix(vec3(0.10, 0.13, 0.22), vec3(0.30, 0.34, 0.42), jour) * ao * (0.72 + 0.28 * n.z) * 0.50 + vec3(0.30, 0.19, 0.10) * ao * max(n.y, 0.0) * 0.5) + so * eclat * vu * 1.15;
	vec2 w = p * 0.021;   // le canal se reflète sur le mur
	k += c * so * pow(1.0 - abs(2.0 * vn(w + vec2(T * 0.21, T * 0.13) + vn(w * 1.7 - T * 0.16) * 1.3) - 1.0), 7.0) * (1.0 - on) * 0.30;
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	COLOR = vec4(pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545)), ca.a);
}

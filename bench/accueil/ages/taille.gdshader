shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge I, la paroi : relief de la roche, calculé une seule fois par format d'écran.
// sortie 0 : hauteur, grain, humidité, creux ; sortie 1 : couleur, et 0 là où la grotte s'ouvre.
// Unités : l'image a 900 de haut.

#include "commun.gdshaderinc"

uniform int sortie = 0;
uniform vec2 R;          // taille de l'image
uniform float S;         // taille des formes
uniform vec4 TR;         // ouverture : centre, rayons
uniform vec4 PA;         // place de la peinture et du menu : la roche y est plus calme
uniform vec4 ME;

float rides(vec2 p, int o) {
	float a = 0.5;
	float s = 0.0;
	float t = 0.0;
	for (int i = 0; i < o; i++) {
		s += a * (1.0 - abs(2.0 * vn(p) - 1.0));
		t += a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 9.1;
		a *= 0.5;
	}
	return s / t;
}

// Cellules : distances aux deux points les plus proches ; leur écart dessine les fissures.
vec2 cellules(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y < 2; y++) {
		for (int x = -1; x < 2; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + vec2(h2(i + g), h2(i + g + 57.0)) - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return vec2(a, b);
}

float calme(vec2 p, vec4 r) {
	vec2 z = p + (vec2(fb(p / S * 5.0 + 3.0, 3), fb(p / S * 5.0 + 71.0, 3)) - 0.5) * 110.0;
	vec2 a = smoothstep(r.xy - 62.0, r.xy + 34.0, z) * (1.0 - smoothstep(r.xy + r.zw - 34.0, r.xy + r.zw + 62.0, z));
	return a.x * a.y;
}

void fragment() {
	vec2 p = UV * R;
	vec2 q = p / S * 3.2 + vec2(3.1, 8.7);
	vec2 w = vec2(fb(q * 0.9, 4), fb(q * 0.9 + 31.0, 4)) - 0.5;
	float large = fb(q * 0.75 + w * 1.3, 3);
	float strate = q.y * 1.7 + fb(q * vec2(0.5, 1.1) + 5.0, 4) * 2.4;
	float tt = fract(strate);
	float levre = smoothstep(0.0, 0.8, tt) * (1.0 - smoothstep(0.86, 1.0, tt));
	float bosse = rides(q * 2.6 + w * 1.5, 4);
	float moyen = fb(q * 7.0 + w * 2.0, 4);
	vec2 v = cellules(q * 1.15 + w * 1.1);
	float fissure = mix(1.0, smoothstep(0.0, 0.045, v.y - v.x), smoothstep(0.5, 0.62, fb(q * 0.8 + 60.0, 3)));
	float piqure = smoothstep(0.68, 0.86, vn(q * 17.0 + w * 4.0)) * smoothstep(0.45, 0.6, fb(q * 2.0 + 90.0, 2));
	float grain = fb(q * 42.0, 3);
	float fin = vn(q * 150.0);
	float k = 1.0 - 0.6 * max(calme(p, PA), calme(p, ME));
	float h = 80.0 * large + k * (20.0 * levre + 22.0 * bosse + 13.0 * moyen) - 13.0 * (1.0 - fissure) * k - 6.0 * piqure + 2.6 * grain + 1.2 * fin;

	// L'ouverture, au bord irrégulier.
	vec2 e = (p - TR.xy) / TR.zw;
	float dp = (length(e) + (fb(p / S * 6.0 + 7.0, 4) - 0.5) * 0.46 - 1.0) * min(TR.z, TR.w);
	float al = smoothstep(-0.8, 0.8, dp);
	h -= 48.0 * exp(-max(dp, 0.0) / 12.0);
	float humide = smoothstep(0.56, 0.76, fb(q * 1.1 + 120.0, 3)) * 0.8 + 0.35 * smoothstep(0.6, 0.8, fb(q * vec2(6.0, 0.6) + 4.0, 3));
	float calcite = 0.0;

	// Concrétions : stalactites au plafond de l'ouverture, stalagmites plus courtes sur le seuil.
	for (int i = 0; i < 26; i++) {
		float f = float(i);
		float a = h2(vec2(f, 3.0));
		float b = h2(vec2(f, 11.0));
		float c = h2(vec2(f, 23.0));
		bool bas = i > 18;
		float ex = (a - 0.5) * 1.86;
		float xi = TR.x + TR.z * ex;
		float yr = TR.w * sqrt(max(0.0, 1.0 - ex * ex));
		float y0 = bas ? TR.y + yr + 4.0 : TR.y - yr - 4.0;
		float sens = bas ? -1.0 : 1.0;
		float L = (bas ? 10.0 + 22.0 * b : 14.0 + 66.0 * b * b) * S / 400.0;
		float W = (3.2 + 7.0 * c) * S / 400.0 * (0.7 + 0.5 * b);
		float u = (p.y - y0) * sens / L;
		if (u < -1.0 || u > 1.0) { continue; }
		float ww = W * pow(1.0 - max(u, 0.0), 0.72) * (1.0 + 0.5 * max(-u, 0.0)) * (1.0 + 0.44 * (vn(vec2(p.y / 7.0, f * 9.0)) - 0.5)) + 0.35;
		float dx = (p.x - xi - (vn(vec2(p.y / 26.0, f)) - 0.5) * 4.0) / ww;
		if (abs(dx) > 1.0) { continue; }
		float z = 66.0 + 20.0 * c + sqrt(1.0 - dx * dx) * W * 1.7 + 1.6 * vn(vec2(dx * 2.0, p.y / 3.0)) - 30.0 * max(-u, 0.0);
		float m = smoothstep(1.0, 1.0 - 1.3 / ww, abs(dx));
		if (z > h || al < 0.5) {
			h = mix(h, z, m);
			al = max(al, m);
			humide = mix(humide, 1.0, m * 0.8);
			calcite = max(calcite, m * 0.75);
		}
	}
	if (sortie == 0) {
		float creux = clamp(0.34 + 0.5 * bosse + 0.38 * moyen + 0.15 * levre, 0.25, 1.0) * mix(0.4, 1.0, fissure) * (1.0 - 0.6 * exp(-max(dp, 0.0) / 9.0) * (1.0 - calcite));
		COLOR = vec4(h, grain * 0.6 + fin * 0.4, humide, creux);
	} else {
		float pa = calme(p, PA);
		vec3 c = mix(vec3(0.56, 0.46, 0.35), vec3(0.38, 0.30, 0.23), fb(q * 1.3 + 2.0, 4));
		c = mix(c, vec3(0.52, 0.28, 0.13), smoothstep(0.5, 0.76, fb(q * 0.85 + 33.0 + w, 4)) * 0.75 * (1.0 - 0.85 * pa));
		c = mix(c, vec3(0.15, 0.125, 0.11), smoothstep(0.57, 0.8, fb(q * 2.1 + 9.0 + w, 4)) * 0.7 * (1.0 - 0.6 * pa));
		c = mix(c, vec3(0.66, 0.57, 0.45), pa * 0.45);
		c *= 1.0 - 0.3 * calme(p, ME);
		c = mix(c, vec3(0.80, 0.74, 0.64), max(calcite, smoothstep(0.62, 0.84, levre * bosse * 1.35) * 0.5));
		c *= (0.72 + 0.5 * grain) * mix(0.42, 1.0, fissure) * (0.62 + 0.45 * moyen + 0.2 * bosse);
		c = mix(c, vec3(0.10, 0.085, 0.075), smoothstep(0.16, 0.0, p.y / R.y) * 0.6);
		COLOR = vec4(c, al);
	}
}

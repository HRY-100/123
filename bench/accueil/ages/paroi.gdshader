shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Âge I, la paroi éclairée, à chaque image : torche avec ombres portées par le relief, foyer hors
// champ, clair de lune par l'ouverture, peintures, menu écrit au kaolin, trait d'ocre du choix,
// dalle de pierre qui sort du mur pour porter les fenêtres. Unités : l'image a 900 de haut.

#include "commun.gdshaderinc"

uniform vec2 R;
uniform vec2 decalage;                                    // l'œil bouge un peu : parallaxe
uniform sampler2D relief : filter_linear_mipmap;
uniform sampler2D couleur : filter_linear;
uniform sampler2D mots : filter_linear;                   // rouge : titre gravé ; vert : menu peint
uniform sampler2D encre_avant : filter_linear;            // peintures : rouge charbon, vert ocre
uniform sampler2D ordre_avant : filter_linear;            // moment du tracé, et posture des pattes
uniform sampler2D encre : filter_linear;
uniform sampler2D ordre : filter_linear;
uniform vec3 torche;
uniform float eclat = 1.0;
uniform float portee = 104.0;
uniform float foyer = 1.0;
uniform float temps = 0.0;
uniform float allume = 1.0;
uniform float trace_avant = 1.0;
uniform float trace = 1.0;
uniform float posture = 0.0;
uniform float passage = 1.0;                              // du choix d'avant au choix visé
uniform float dalle = 0.0;
uniform float lune = 1.0;
uniform vec4 cadre;                                       // place de la peinture
uniform vec4 TR;
uniform vec4 choix_avant;
uniform vec4 choix;
uniform vec4 D;                                           // dalle : centre, demi-tailles
uniform vec4 goutte;
uniform vec4 doigts[12];                                  // traces laissées par la souris

float forme_dalle(vec2 q, float g) {
	if (dalle <= 0.0) { return 0.0; }
	vec2 d = abs(q - D.xy) - D.zw + 13.0;
	float s = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - 13.0;
	if (s > 16.0) { return 0.0; }
	if (s < -18.0) { return 1.0; }
	float b = vn(q * 0.075) * 0.62 + vn(q * 0.21) * 0.3 + g * 0.08;
	return smoothstep(2.5, -4.5, s + (b - 0.42) * 17.0);
}

float hauteur(vec2 q, float l) {
	vec4 m = textureLod(relief, q / R, l);
	float e = forme_dalle(q, m.g) * dalle;
	return mix(m.r, 58.0 + m.r * 0.15, e) + 34.0 * e - textureLod(mots, q / R, 0.0).r * 5.5 * (1.0 - e);
}

float zone(vec2 q, vec4 s) {
	vec2 u = (q - s.xy) / s.zw;
	return step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
}

// Balayage de doigts chargés d'ocre : bords secs, stries, fin qui s'épuise.
float coup(vec2 q, vec4 s, float av) {
	vec2 u = (q - s.xy) / s.zw;
	if (u.x < -0.02 || u.x > 1.04 || u.y < 0.0 || u.y > 1.0) { return 0.0; }
	float r = vn(vec2(u.x * 5.0 + s.y, u.y * 17.0));
	float f = vn(vec2(u.x * 34.0, u.y * 60.0));
	float y = u.y + (vn(vec2(u.x * 7.0, s.y)) - 0.5) * 0.16;
	float x = u.x + (r - 0.5) * 0.13;
	float b = smoothstep(0.03, 0.17, y) * (1.0 - smoothstep(0.8, 0.95, y)) * smoothstep(-0.01, 0.03, x) * (1.0 - smoothstep(av - 0.05, av, x));
	return b * smoothstep(0.16 + u.x * 0.36, 0.42 + u.x * 0.38, r * 0.62 + f * 0.5 + 0.16);
}

void fragment() {
	vec2 p = UV * R;
	vec4 m0 = textureLod(relief, p / R, 1.0);
	vec2 q = clamp(p - decalage * (m0.r - 60.0) / 60.0, vec2(1.0), R - 1.0);
	vec4 m = textureLod(relief, q / R, 0.0);
	vec4 ca = textureLod(couleur, q / R, 0.0);
	float e = forme_dalle(q, m.g) * dalle;
	float al = max(ca.a, e);
	if (al < 0.004) {   // dehors : seule la goutte qui tombe d'une concrétion
		float g = goutte.w * smoothstep(1.3, 0.2, abs(p.x - goutte.x)) * step(abs(p.y - goutte.y), goutte.z);
		COLOR = vec4(vec3(0.62, 0.74, 0.9) * g, g * 0.3);
	} else {
		vec2 x = vec2(1.1, 0.0);
		vec2 X = vec2(4.0, 0.0);
		float h = hauteur(q, 0.0);
		vec2 g = 0.33 * vec2(hauteur(q + x, 0.0) - hauteur(q - x, 0.0), hauteur(q + x.yx, 0.0) - hauteur(q - x.yx, 0.0))
				+ 0.05 * vec2(hauteur(q + X, 1.5) - hauteur(q - X, 1.5), hauteur(q + X.yx, 1.5) - hauteur(q - X.yx, 1.5));
		vec3 n = normalize(vec3(-g * 0.82, 1.0));
		vec3 c = ca.rgb;
		float gn = smoothstep(0.22, 0.62, m.g + 0.12);

		// Peintures : le pigment accroche les saillies du grain ; deux postures alternent à la flamme.
		vec2 f = (q - cadre.xy) / cadre.zw;
		if (f.x > 0.0 && f.x < 1.0 && f.y > 0.0 && f.y < 1.0) {
			vec2 pigment = textureLod(encre, f, 0.0).rg;
			vec2 rang = textureLod(ordre, f, 0.0).rg;
			float r = smoothstep(rang.r - 0.012, rang.r + 0.03, trace * 1.05) * step(0.001, trace);
			float ph = rang.g < 0.25 ? 1.0 : (rang.g < 0.75 ? mix(0.22, 1.0, posture) : mix(1.0, 0.22, posture));
			vec2 i = pigment * r * ph;
			if (trace_avant < 1.0) {
				float d = vn(q * 0.55) * 0.6 + vn(q * 0.11) * 0.4;
				i = max(i, textureLod(encre_avant, f, 0.0).rg * (1.0 - smoothstep(d - 0.12, d + 0.12, trace_avant * 1.25)));
			}
			float a = (1.0 - e) * (0.35 + 0.65 * gn);
			c = mix(c, vec3(0.47, 0.165, 0.08), clamp(i.g * 1.15, 0.0, 1.0) * a * 0.8);
			c = mix(c, vec3(0.045, 0.036, 0.03), clamp(i.r * 1.25, 0.0, 1.0) * a * 0.93);
		}
		for (int i = 0; i < 12; i++) {
			vec4 t = doigts[i];
			if (t.w <= 0.0) { continue; }
			float d = length(q - t.xy) / t.z + (m.g - 0.5) * 0.7;
			c = mix(c, vec3(0.49, 0.165, 0.07), (1.0 - e) * t.w * (smoothstep(1.0, 0.62, d) * 0.9 + 0.32 * smoothstep(2.6, 0.9, d) * step(0.63, vn(q * 0.9))));
		}

		// Le choix : trait d'ocre, puis lettres au kaolin ; le titre est gravé.
		vec3 u = textureLod(mots, q / R, 0.0).rgb;
		float se = max(coup(q, choix, passage * 1.12), coup(q, choix_avant, 1.12) * (1.0 - smoothstep(0.0, 0.45, passage))) * (1.0 - e);
		c = mix(c, vec3(0.60, 0.215, 0.09) * (0.8 + 0.4 * m.g), se * 0.96);
		float on = max(zone(q, choix) * passage, zone(q, choix_avant) * (1.0 - passage));
		c = mix(c, mix(vec3(0.86, 0.77, 0.62), vec3(1.0, 0.93, 0.79), on), u.g * (1.0 - e) * (0.55 + 0.45 * gn) * allume);
		c = mix(c, vec3(0.93, 0.80, 0.60), smoothstep(0.25, 0.75, u.r) * (1.0 - e) * 0.8 * allume);

		// Dalle : silex sombre, cassures claires sur l'arête.
		float ar = e * (1.0 - e) * 4.0;
		c = mix(c, mix(vec3(0.235, 0.216, 0.203), vec3(0.36, 0.33, 0.305), m.g) * (0.78 + 0.4 * m.a), e);
		c = mix(c, vec3(0.62, 0.55, 0.47), ar * 0.75 * dalle);
		c = c * c;
		float we = m.b * (1.0 - e) * (1.0 - se);
		c *= 1.0 - 0.34 * we;

		// Torche, et ombre portée par le relief.
		vec3 dir = torche - vec3(q, h);
		float L = max(length(dir.xy), 1.0);
		float mx = min(L, 190.0);
		float oc = 0.0;
		float j = ign(FRAGCOORD.xy + fract(temps * 7.0) * 61.0);
		for (int i = 0; i < 13; i++) {
			float t = (float(i) + j) / 13.0;
			float s = mx * t * t + 2.0;
			oc = max(oc, (hauteur(q + dir.xy / L * s, 1.0) - h - dir.z * s / L) / (3.5 + s * 0.11));
		}
		float sh = 1.0 - smoothstep(0.06, 1.05, oc);
		float d = length(dir);
		float at = 1.0 / (1.0 + d * d / (portee * portee));
		at *= eclat * sqrt(at);
		vec3 l = dir / d;
		vec3 hv = normalize(l + vec3(0.0, 0.0, 1.0));
		float nl = max(dot(n, l), 0.0);
		float sp = pow(max(dot(n, hv), 0.0), mix(14.0, 70.0, we)) * (0.05 + 0.75 * we) + ar * 0.25 * nl;
		vec3 feu = vec3(1.0, 0.60, 0.31);
		float ao = mix(m.a, 1.0, e * 0.8);
		vec3 k = c * (vec3(0.030, 0.030, 0.034) * ao + feu * at * nl * sh * 4.7 + feu * at * ao * 0.34) + feu * sp * sh * at * 1.3;

		// Foyer hors champ, en contre-plongée.
		vec3 F = vec3(R.x * 0.46, R.y + 42.0, 120.0) - vec3(q, h);
		float fd = length(F);
		k += c * vec3(1.0, 0.42, 0.16) * foyer * max(dot(n, F / fd), 0.0) * ao / (1.0 + fd * fd / (R.y * R.y * 0.07)) * 1.25;

		// Clair de lune par l'ouverture, et son rai.
		vec3 M = vec3(TR.xy - q, 105.0);
		float md = length(M);
		k += (c * max(dot(n, M / md), 0.0) * ao * 1.7 + 0.10 * pow(max(dot(n, normalize(M / md + vec3(0.0, 0.0, 1.0))), 0.0), 30.0) * (0.2 + we)) * vec3(0.34, 0.50, 0.80) * lune / (1.0 + md * md / (TR.w * TR.w * 2.2));
		vec2 dr = normalize(vec2(-0.36, 1.0));
		vec2 rp = q - TR.xy;
		float s = dot(rp, dr) / TR.w;
		float la = abs(dot(rp, vec2(dr.y, -dr.x))) / (TR.z * (0.42 + 0.10 * s));
		float ra = smoothstep(1.0, 0.1, la) * exp(-max(s, 0.0) * 0.85) * smoothstep(-0.2, 0.7, s) * (0.55 + 0.65 * vn(vec2(dot(rp, vec2(dr.y, -dr.x)) * 0.03 + temps * 0.05, s * 1.4 - temps * 0.12)));
		k += vec3(0.10, 0.15, 0.24) * ra * 0.34 * lune * (1.0 - e);
		k *= mix(1.0, 0.36 + 0.42 * e, dalle);
		vec2 vi = (p / R - 0.5) * 1.25;
		k *= 1.0 - 0.42 * dot(vi, vi);
		k += (vec3(0.95, 0.86, 0.70) * u.g * mix(0.17, 0.42, on) + vec3(0.30, 0.075, 0.022) * se * 0.36 * (1.0 - u.g) + vec3(0.62, 0.50, 0.36) * smoothstep(0.25, 0.75, u.r) * 0.2) * (1.0 - e) * allume;
		k *= 1.2;
		k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
		k = pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
		k = mix(vec3(dot(k, vec3(0.3, 0.59, 0.11))), k, 0.8);
		k += (ign(FRAGCOORD.xy) - 0.5) / 255.0;
		COLOR = vec4(k, 1.0) * al;
	}
}

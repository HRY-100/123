shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge IV : relief et couleur de la salle, calculés une seule fois par format d'écran.
// sortie 0 : hauteur, grain, vitrail, creux ; sortie 1 : couleur, et 0 là où la rose s'ouvre dehors.
#include "salle_04.gdshaderinc"

uniform int sortie = 0;

float arc(vec2 q) {   // le jour de la fenêtre : montants, et arc brisé au-dessus de 150
	float y = q.y - 150.0;
	return y > 0.0 ? abs(q.x) - 138.0 : length(vec2(abs(q.x) + 29.6, y)) - 167.6;
}

float rose(vec2 q) {
	q -= vec2(0.0, 88.0);
	float d = length(q) - 31.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + 0.3927;
		d = min(d, length(q - vec2(cos(a), sin(a)) * 37.0) - 14.6);
	}
	return d;
}

float ecoin(vec2 q) {
	q = vec2(abs(q.x) - 93.0, q.y - 116.0);
	float d = length(q) - 9.0;
	for (int i = 0; i < 3; i++) {
		float a = float(i) * 2.0944 - 1.5708;
		d = min(d, length(q - vec2(cos(a), sin(a)) * 9.5) - 8.0);
	}
	return d;
}

float panneau(vec2 q) {
	vec2 d = abs(q - vec2(0.0, 255.0)) - vec2(125.0, 104.0);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float boudin(float d, float c, float w) {
	float u = (d - c) / w;
	return abs(u) < 1.0 ? sqrt(1.0 - u * u) * w : 0.0;
}

// Chêne : fil vertical, cernes, nœuds. Rend couleur et hauteur.
vec4 chene(vec2 q, float pl) {
	float id = floor(q.x / pl);
	float fx = fract(q.x / pl) * pl;
	vec2 u = vec2(fx + id * 41.0, q.y + id * 173.0);
	float w = fb(vec2(u.x * 0.035, u.y * 0.006), 3);
	float ce = sin(u.x * 0.32 + w * 21.0 + sin(u.y * 0.011 + id) * 2.4);
	float fi = fb(vec2(u.x * 0.85, u.y * 0.022), 4);
	float po = smoothstep(0.62, 0.8, vn(vec2(u.x * 1.1, u.y * 0.05)));
	vec2 kc = vec2(pl * (0.3 + 0.4 * h2(vec2(id, 4.0))), mod(h2(vec2(id, 9.0)) * 640.0, 460.0) + 60.0);
	vec2 kd = (vec2(fx, mod(q.y, 520.0)) - kc) / vec2(7.0, 11.0);
	float kn = exp(-dot(kd, kd));
	float gr = min(fx, pl - fx);
	float h = 5.0 * fi + 1.6 * ce * (0.4 + fi) - 1.5 * po - 3.0 * kn - 9.0 * smoothstep(2.2, 0.4, gr);
	vec3 c = mix(vec3(0.375, 0.285, 0.200), vec3(0.255, 0.190, 0.135), fi * 0.75 + 0.2 * ce);
	c = mix(c, vec3(0.45, 0.36, 0.26), smoothstep(0.55, 0.9, w) * 0.45);
	c *= 0.80 + 0.40 * h2(vec2(id, 2.0));
	c = mix(c, vec3(0.12, 0.085, 0.06), max(po * 0.30, kn * 0.8));
	return vec4(c * (smoothstep(0.2, 2.4, gr) * 0.85 + 0.15), h);
}

void fragment() {
	vec2 p = UV * R;
	float k = WI.z;
	vec2 q = loc(p);
	float er = fb(p * 0.021 + 4.0, 4);
	float gr = fb(p * 0.34, 3);
	float g2 = vn(p * 0.95);
	// Appareil de pierre, assises décalées
	vec2 bs = vec2(122.0, 50.0) * k;
	float ry = floor(p.y / bs.y);
	float ox = mod(ry, 2.0) * 0.5 * bs.x + (h2(vec2(ry, 3.0)) - 0.5) * 26.0 * k;
	vec2 bi = vec2(floor((p.x + ox) / bs.x), ry);
	vec2 bd = bs * 0.5 - 1.1 * k - abs(vec2(p.x + ox, p.y) - (bi + 0.5) * bs);
	float b1 = h2(bi);
	float br = smoothstep(-0.4, 2.6 * k, min(bd.x, bd.y) + (vn(p * 0.2) - 0.5) * 1.4);
	float h = 58.0 + br * (3.0 + 4.0 * b1) + 7.0 * (er - 0.5) + 1.5 * gr + 0.7 * g2 - 4.0 * smoothstep(0.70, 0.9, fb(p * 0.05 + 20.0, 3)) * br;
	vec3 c = mix(vec3(0.43, 0.405, 0.37), vec3(0.33, 0.315, 0.30), b1) * (0.84 + 0.34 * h2(bi + 31.0));
	c = mix(c * 0.55, c, br) * (0.80 + 0.36 * gr);
	c = mix(c, vec3(0.17, 0.16, 0.15), smoothstep(0.55, 0.85, fb(vec2(p.x * 0.03, p.y * 0.007) + 9.0, 4)) * 0.5);
	float ao = mix(0.6, 1.0, br);
	float gl = 0.0;
	float al = 1.0;
	float d = arc(q);
	if (d < 34.0 && q.y < 372.0) {   // voussures : trois tores et leurs gorges
		float m = 34.0 - d;
		float pf = boudin(d, 27.0, 6.0) + boudin(d, 15.0, 5.0) + boudin(d, 5.0, 4.5);
		float t = smoothstep(34.0, 31.0, d);
		h = mix(h, 54.0 + pf * 1.9 - max(0.0, 14.0 - d) * 0.9, smoothstep(34.0, 32.0, d));
		c = mix(c, vec3(0.42, 0.395, 0.36) * (0.84 + 0.3 * er + 0.12 * gr), t);
		ao *= mix(1.0, 0.5 + 0.5 * smoothstep(0.0, 4.0, pf), t);
		float cl = fract(atan(q.x, 150.0 - q.y) * 3.4 + 0.5);
		if (q.y < 150.0) { c *= mix(0.72, 1.0, smoothstep(0.0, 0.03, min(cl, 1.0 - cl))); }
	}
	if (d < 0.0 && q.y < 366.0) {   // remplage : rose, écoinçons, panneau de verre
		float r = rose(q);
		float a = panneau(q);
		float o = min(min(r, ecoin(q)), a);
		float ba = boudin(o, 4.6, 4.4) * 1.7 + boudin(abs(length(q - vec2(0.0, 88.0)) - 59.0), 0.0, 4.0) * 1.5 * step(0.0, o);
		h = 26.0 + ba + 1.2 * gr;
		c = vec3(0.40, 0.375, 0.345) * (0.80 + 0.3 * er + 0.14 * gr);
		ao = (0.55 + 0.45 * smoothstep(0.0, 5.0, ba)) * (d > -3.0 ? 0.6 : 1.0);
		if (o < 0.0) {
			h = 2.0;
			gl = a < 0.0 ? 1.0 : 0.0;
			al = a < 0.0 ? 1.0 : smoothstep(-1.2 / k, 0.0, o);
			if (a >= 0.0) {
				vec2 v = q - vec2(0.0, 88.0);
				float ra = abs(sin(atan(v.y, v.x) * 4.0)) * length(v) * 0.25 - 0.7;
				float pb = r < 0.0 ? min(abs(length(v) - 31.0) - 0.8, length(v) > 31.0 ? ra : 9.0) : 9.0;
				float t = smoothstep(0.6, -0.3, pb);
				al = max(al, t);
				h = mix(h, 5.0, t);
				c = mix(c, vec3(0.12, 0.12, 0.125), t);
				ao = mix(ao, 1.0, t);
			}
		}
	}
	float y = q.y - 362.0;   // appui de la fenêtre
	if (abs(q.x) < 172.0 && y > -1.0 && y < 13.0) {
		h = 60.0 + 20.0 * (y < 5.0 ? 1.0 : mix(1.0, 0.35, smoothstep(5.0, 13.0, y)));
		c = vec3(0.44, 0.415, 0.38) * (0.82 + 0.3 * er + 0.14 * gr);
		ao = 1.0;
	} else if (y >= 13.0 && y < 30.0 && abs(q.x) < 176.0) {
		ao *= 0.45 + 0.55 * smoothstep(13.0, 30.0, y);
	}
	float s = ro(p, PO, 3.0);   // porte : cadre chanfreiné, planches
	if (s < 9.0) {
		float t = clamp(s / 9.0, 0.0, 1.0);
		h = mix(38.0, h, t * t);
		c *= mix(0.62, 1.0, t);
		ao *= mix(0.4, 1.0, t);
	}
	if (s < 0.0) {
		vec4 w = chene(p - PO.xy + PO.zw, 58.0);
		h = 30.0 + w.w;
		c = w.rgb;
		ao = 0.55 + 0.45 * smoothstep(0.0, -16.0, s);
		gr = fract(gr * 3.0);
		gl = 0.0;
		al = 1.0;
	}
	COLOR = sortie == 0 ? vec4(h, gr * 0.6 + g2 * 0.4, gl, ao) : vec4(c, al);
}

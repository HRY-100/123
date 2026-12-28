shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VI, à chaque image : la machine à vapeur à balancier devant la ville, éclairée par la verrière et par le
// foyer de la chaudière. Les bielles sont calculées par decor_06.gd ; ici, seulement leur dessin.
#include "halle_06.gdshaderinc"

#define BALANCIER 148.0
#define MANIVELLE 40.0
#define VOLANT vec2(148.0, 135.0)

uniform sampler2D relief : filter_linear, repeat_disable;    // hauteur, brillance, plan, creux
uniform sampler2D couleur : filter_linear, repeat_disable;
uniform sampler2D lettres : filter_linear, repeat_disable;   // rouge : lettres de laiton ; bleu : cadran
uniform vec2 CAM;
uniform float T;
uniform float EN;                  // la lumière gagne la halle
uniform float DT;                  // une fenêtre est ouverte
uniform float Q;                   // passage de la plaque quittée à la plaque choisie
uniform float TH;                  // angle du volant, du balancier ; régulateur : écart et tour
uniform float PH;
uniform float GS;
uniform float GA;
uniform float LE;                  // cadran : secteur choisi, retard du levier, aiguille de réponse
uniform float TR;
uniform float AI;
uniform float VT;                  // tour du robinet
uniform vec4 S0;                   // plaque quittée, plaque choisie
uniform vec4 S1;
uniform vec4 VP[5];                // jets de vapeur : bouche, âge, force ; sens, longueur, largeur
uniform vec4 VD[5];

const vec3 ACIER = vec3(0.52, 0.52, 0.50);
const vec3 SL = vec3(-0.56, -0.58, 0.59);
const vec3 SF = vec3(0.60, 0.62, 0.505);

struct Vue {
	vec3 k;     // couleur et opacité déjà posées
	float al;
	vec3 su;    // jour de la verrière, sa force ; force du foyer
	float lw;
	float fu;
};

vec3 autour(Vue o, vec3 n, float po) {
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	float w = max(dot(r, SL), 0.0);
	return (0.050 + 0.12 * smoothstep(-0.5, 0.8, -r.y) + 0.32 * pow(w, 3.0) + 1.05 * pow(w, po)) * o.su * o.lw + vec3(1.0, 0.40, 0.12) * 0.62 * pow(max(dot(r, SF), 0.0), 3.0) * o.fu;
}

// Couleur c sous la lumière : mate sous 0,5 de brillance, métal poli au-dessus.
vec3 mat(Vue o, vec3 c, float g, vec3 n, float ao) {
	float m = smoothstep(0.5, 0.75, g);
	vec3 d = c * (o.su * o.lw * max(dot(n, SL), 0.0) * 1.55 + vec3(1.0, 0.42, 0.14) * o.fu * max(dot(n, SF), 0.0) * 1.15 + vec3(0.12, 0.13, 0.15) * ao) + autour(o, n, 26.0) * 0.10 * g;
	return mix(d, c * autour(o, n, mix(8.0, 34.0, g)) * 1.9 * mix(0.5, 1.0, ao), m);
}

vec3 ton(vec3 k) {
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	return pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
}

void met(inout Vue o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	o.k = mix(o.k, c, a);
	o.al = max(o.al, a);
}

float aa(float d) { return smoothstep(0.7 / ES, -0.7 / ES, d); }

// Tige ronde entre deux points.
void tige(inout Vue o, vec2 e, vec2 a, vec2 b, float ra, float rb, vec3 c, float g) {
	float t;
	float d = seg(e, a, b, t);
	float w = mix(ra, rb, t);
	if (d > w + 1.0) { return; }
	vec2 u = normalize(b - a);
	vec2 pn = vec2(-u.y, u.x);
	float x = clamp(dot(e - a, pn) / w, -1.0, 1.0);
	met(o, mat(o, c, g, normalize(vec3(pn * x, sqrt(max(0.03, 1.0 - x * x)))), 1.0), aa(d - w));
}

// Bague : disque chanfreiné, son axe au centre.
void bague(inout Vue o, vec2 e, vec2 c, float r, vec3 co, float g, float ax) {
	vec2 v = e - c;
	float d = length(v);
	if (d > r + 1.0) { return; }
	vec2 u = v / max(d, 0.01);
	vec3 k = mat(o, co, g, normalize(vec3(u * smoothstep(r * 0.66, r, d) * 1.3, 1.0)), 1.0);
	if (ax > 0.0) {
		k = mix(k, mat(o, ACIER * 0.75, 0.72, normalize(vec3(-u * smoothstep(ax * 0.4, ax, d) * 0.8, 1.0)), 0.8), aa(d - ax));
		k *= 1.0 - 0.5 * smoothstep(1.6, 0.0, abs(d - ax));
	}
	met(o, k, aa(d - r));
}

float rayons(float an) { return mod(an + 0.5236, 1.0472) - 0.5236; }   // écart au plus proche des six bras

// Ce que le volant cache du jour.
float ombre_volant(vec2 e) {
	float r = length(e);
	if (r > 122.0) { return 0.0; }
	float d = min(abs(r - 109.5) - 8.5, min(max(abs(r * sin(rayons(atan(e.y, e.x) - TH))) - 8.0, r - 109.0), r - 24.0));
	return smoothstep(3.0, -3.0, d);
}

// Volant : jante dentée, six bras, moyeu boulonné.
void volant(inout Vue o, vec2 e) {
	float r = length(e);
	if (r > 124.0) { return; }
	float at = atan(e.y, e.x);
	float an = at - TH;
	vec2 u = e / max(r, 0.01);
	vec2 tg = vec2(-u.y, u.x);
	float q = rayons(an);
	float t = r * sin(q);
	float w = mix(10.5, 6.2, r * cos(q) / 109.0) + 9.0 * exp(-(101.0 - r) / 7.0) + 7.0 * exp(-(r - 24.0) / 6.0);
	if (r < 103.0 && r > 16.0 && abs(t) < w + 1.0) {
		float sa = at - q;
		float x = clamp(t / w, -1.0, 1.0);
		vec3 c = mix(VERT, vec3(0.19, 0.018, 0.010), smoothstep(0.10, 0.05, abs(abs(x) - 0.52)) * step(30.0, r) * step(r, 94.0));
		met(o, mat(o, c, 0.42, normalize(vec3(vec2(-sin(sa), cos(sa)) * x * 0.9, sqrt(max(0.05, 1.0 - x * x)))), 1.0), aa(abs(t) - w));
	}
	float x = (r - 109.5) / 8.5;
	float d = max(100.8 - r, r - 118.0 - 3.4 * smoothstep(-0.35, 0.35, sin(an * 78.0)));
	if (d < 1.0) {
		bool dent = r > 118.0;
		float b = dent ? 0.0 : smoothstep(0.62, 0.95, abs(x)) * sign(x);
		float gorge = smoothstep(0.16, 0.06, abs(x));
		vec3 n = normalize(vec3(u * (b * 1.1 + gorge * x * 5.0) + (r > 117.0 ? tg * cos(an * 78.0) * 0.8 : vec2(0.0)), 1.0));
		float jt = mod(an, 0.5236) - 0.2618;   // jantes assemblées, un boulon de chaque côté du joint
		vec3 c = r > 117.0 ? FER * 2.2 : ACIER * 0.52 * (0.72 + 0.4 * vn(vec2(an * 4.0, r * 2.6))) * (0.75 + 0.4 * vn(vec2(an * 3.0, 2.0)));
		vec3 k = mat(o, c, r > 117.0 ? 0.45 : 0.66, n, 1.0 - 0.5 * gorge);
		k *= 1.0 - 0.75 * smoothstep(1.1, 0.3, abs(jt * r));
		vec2 bo = vec2(abs(jt) * r - 6.0, x * 8.5 - 4.6);
		k = mix(k, mat(o, ACIER * 0.6, 0.62, normalize(vec3((u * bo.y + tg * bo.x * sign(jt)) * 0.41, 1.0)), 1.0), aa(length(bo) - 2.0));
		met(o, k, aa(d));
	}
	bague(o, e, vec2(0.0), 25.0, VERT, 0.42, 0.0);
	if (r < 22.0) {
		for (int i = 0; i < 6; i++) {
			float g = TH + 0.5236 + float(i) * 1.0472;
			bague(o, e, vec2(cos(g), sin(g)) * 16.5, 2.7, ACIER * 0.6, 0.66, 0.0);
		}
	}
}

// Nuage de vapeur : densité, éclairement.
vec2 nuage(vec2 q, vec4 a, vec4 b) {
	vec2 v = q - a.xy;
	float s = dot(v, b.xy);
	float t = dot(v, vec2(-b.y, b.x));
	float lo = b.z;
	if (a.w <= 0.003 || s < -14.0 || s > lo * 1.25) { return vec2(0.0); }
	float w = b.w * (0.35 + 1.5 * pow(max(s, 0.0) / lo, 0.75));
	if (abs(t) > w * 2.0) { return vec2(0.0); }
	vec2 z = (vec2(s / lo * 3.2 - a.z * 2.6, t / lo * 4.2) * 1.7 + a.xy * 0.013) * clamp(lo / 110.0, 0.45, 1.0) * 2.1;
	float n = fb(z + vec2(0.0, a.z * 0.3), 3);
	float en = exp(-t * t / (w * w)) * smoothstep(-4.0, 4.0, s) * smoothstep(lo * 1.2, lo * 0.25, s);
	return vec2(clamp(smoothstep(0.22, 1.02, n * 0.90 + en * 0.55 - 0.18) * en * a.w * 1.35, 0.0, 1.0), clamp(0.5 + (n - fb(z + vec2(0.30, 0.40), 3)) * 3.2, 0.0, 1.0));
}

// Verre encrassé : au-dehors, trois cheminées et leur fumée devant la ville.
void vitre(inout Vue o, vec2 p, float crasse) {
	vec2 w = (p - WN.xy) / ES + CAM * 0.8;
	float a = crasse * 0.80;
	vec3 c = textureLod(couleur, p / R, 0.0).rgb * (1.1 + 1.4 * smoothstep(0.2, 1.0, EN));
	const vec2 BOUCHES[3] = { vec2(-93.0, -46.0), vec2(-52.0, -8.0), vec2(58.0, -24.0) };
	float ch = 0.0;
	for (int i = 0; i < 3; i++) {
		float x = w.x - BOUCHES[i].x;
		float hy = BOUCHES[i].y;
		float b = min(abs(x) - mix(5.2, 9.0, clamp((w.y - hy) / 110.0, 0.0, 1.0)), boite(vec2(x, w.y - hy - 3.0), vec2(7.4, 2.8)));
		ch = max(ch, smoothstep(0.6, -0.6, max(b, hy - w.y)));
		float s = hy - w.y;
		if (s <= -2.0) { continue; }
		float ox = x - s * 0.55 - 6.0 * sin(s * 0.035 - T * 0.3) * s / 60.0;
		float wd = 5.0 + s * 0.34;
		float n = fb(vec2(ox * 0.045 + float(i) * 7.0, s * 0.035 - T * 0.32), 4);
		float en = ox * ox / (wd * wd);
		float la = smoothstep(0.34, 0.74, n + 0.42 * exp(-en) - 0.12) * exp(-en / 1.7) * smoothstep(0.0, 6.0, s + 2.0) * mix(0.75, 0.25, smoothstep(0.0, 110.0, s));
		c = mix(c, mix(vec3(0.008, 0.007, 0.0065), vec3(0.085, 0.052, 0.032), clamp(0.35 - ox / wd * 0.4 + (n - 0.5) * 1.4, 0.0, 1.0)), la / (la + a * (1.0 - la) + 1e-3));
		a = a + la * (1.0 - a);
	}
	c = mix(c, vec3(0.017, 0.010, 0.008) * (1.0 + 0.8 * smoothstep(-0.6, 0.6, sin(w.y * 1.4))), ch * 0.96);
	o.al = mix(1.0, max(a, ch * 0.965), smoothstep(0.05, 0.8, EN));
	o.k = c * smoothstep(0.0, 0.8, EN);
}

// Plaque rouge : elle rougit de gauche à droite quand on la choisit.
float choisie(vec2 q, vec4 b) { return step(max(abs(q.x - b.x) - b.z, abs(q.y - b.y) - b.w), 0.0); }

vec2 pente(sampler2D s, vec2 q, float d) {
	return vec2(textureLod(s, (q + vec2(d, 0.0)) / R, 0.0).r - textureLod(s, (q - vec2(d, 0.0)) / R, 0.0).r,
			textureLod(s, (q + vec2(0.0, d)) / R, 0.0).r - textureLod(s, (q - vec2(0.0, d)) / R, 0.0).r);
}

void halle(inout Vue o, vec2 q, vec4 m) {
	vec3 c = textureLod(couleur, q / R, 0.0).rgb;
	vec3 u = textureLod(lettres, q / R, 0.0).rgb;
	float gl = m.g;
	float devant = step(1.5, m.b);
	vec2 gr = 0.5 * pente(relief, q, 1.0) + (pente(lettres, q, 0.8) + pente(lettres, q, 1.9)) * 1.1 * devant;
	float fr1 = (q.x - S1.x) / S1.z * 0.5 + 0.5;
	float on = choisie(q, S1) * smoothstep(0.0, 0.06, Q * 1.12 - fr1);
	float ro = max(on, choisie(q, S0) * (1.0 - smoothstep(0.0, 0.06, Q * 1.12 - ((q.x - S0.x) / S0.z * 0.5 + 0.5))));
	if (m.b > 1.5 && gl < 0.5 && ro > 0.0 && q.y > TI) { c = mix(c, vec3(0.080, 0.0070, 0.0055) * (0.8 + 0.4 * vn(q * 0.06)), ro); }
	float le = smoothstep(0.35, 0.62, u.r) * devant;
	c = mix(c, LAITON * (q.y < TI ? 1.75 : mix(1.18, 1.40, ro)), le);
	gl = mix(gl, 0.70, le);
	vec2 d = q - TL.xy;
	float r = length(d);
	if (r < TL.z * 0.93) {   // cadran : le secteur choisi, les traits et les chiffres
		float si = step(abs(atan(d.x, -d.y) + 1.9199 - LE * 0.76794), 0.384) * step(TL.z * 0.30, r) * step(r, TL.z * 0.90);
		c = mix(c, vec3(0.24, 0.020, 0.013), si * 0.90);
		c = mix(c, mix(vec3(0.022, 0.020, 0.018), vec3(0.85, 0.80, 0.68), si), smoothstep(0.3, 0.6, u.b));
	}
	o.k = mat(o, c, gl, normalize(vec3(-gr, 1.0)), m.a);
	o.al = 1.0;
	o.k += o.su * o.lw * c * on * (1.0 - smoothstep(0.0, 0.10, abs(Q * 1.12 - fr1))) * 2.4 * (1.0 - Q);
}

// Piston, tiroir, régulateur à boules, parallélogramme de Watt, balancier, manivelle et bielle.
void machine(inout Vue o, vec2 e) {
	vec2 cs = vec2(cos(PH), sin(PH));
	vec2 ad = cs * BALANCIER;
	vec2 kq = VOLANT + MANIVELLE * vec2(cos(TH), sin(TH));
	vec2 cr = vec2(-BALANCIER, -ad.y + 28.0);
	if (e.y < 76.0 && e.y > cr.y - 8.0) { tige(o, e, cr, vec2(-BALANCIER, 92.0), 3.3, 3.3, ACIER * 1.15, 0.88); }
	float yv = 92.0 + 7.0 * sin(TH + 1.75);
	if (e.y < 102.0 && e.y > yv - 12.0) {
		tige(o, e, vec2(-105.0, yv), vec2(-105.0, 112.0), 2.0, 2.0, ACIER, 0.84);
		tige(o, e, vec2(-111.0, yv), vec2(-99.0, yv), 2.6, 2.6, LAITON, 0.74);
	}
	if (abs(e.x + 66.0) < 40.0 && e.y > 78.0 && e.y < 166.0) {
		vec2 g0 = vec2(-66.0, 88.0);
		vec2 b = vec2(33.0 * sin(GS) * cos(GA), 33.0 * cos(GS));
		vec2 collier = vec2(-66.0, 88.0 + b.y * 1.24);
		tige(o, e, g0, vec2(-66.0, 164.0), 2.1, 2.1, ACIER, 0.8);
		for (int i = 0; i < 2; i++) {
			vec2 v = vec2(i == 0 ? -b.x : b.x, b.y);
			tige(o, e, g0, g0 + v, 1.7, 1.7, ACIER * 0.9, 0.74);
			tige(o, e, g0 + v * 0.62, collier, 1.3, 1.3, ACIER * 0.9, 0.74);
		}
		bague(o, e, collier, 5.0, LAITON, 0.76, 0.0);
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? -1.0 : 1.0;
			vec2 v = (e - g0 - vec2(s * b.x, b.y)) / (8.6 + s * sin(GA) * 0.9);
			float d = length(v);
			if (d < 1.1) { met(o, mat(o, LAITON, 0.82, normalize(vec3(v, sqrt(max(0.02, 1.0 - d * d)))), 1.0), aa((d - 1.0) * 8.6)); }
		}
		bague(o, e, g0, 4.6, LAITON, 0.76, 0.0);
	}
	vec2 bm = -ad * 0.5;
	vec2 dm = bm + cr + ad;
	tige(o, e, dm, vec2(-14.0, 36.0), 1.8, 1.8, ACIER * 0.85, 0.74);
	tige(o, e, cr, dm, 2.0, 2.0, ACIER * 0.85, 0.74);
	tige(o, e, -ad, cr, 3.0, 3.0, ACIER * 0.9, 0.76);
	tige(o, e, bm, dm, 2.6, 2.6, ACIER * 0.9, 0.76);
	bague(o, e, dm, 4.0, LAITON, 0.75, 0.0);
	bague(o, e, cr, 7.5, LAITON, 0.76, 2.6);
	vec2 b = vec2(dot(e, cs), dot(e, vec2(-cs.y, cs.x)));   // le balancier de fonte
	float d = max(abs(b.y) - mix(24.0, 9.0, pow(min(abs(b.x) / BALANCIER, 1.0), 1.6)), abs(b.x) - BALANCIER);
	d = min(min(d, length(vec2(abs(b.x) - BALANCIER, b.y)) - 11.5), length(b) - 26.0);
	if (d < 1.0) {
		float rec = smoothstep(-5.2, -4.0, d);
		vec3 n = normalize(vec3(cs.yx * vec2(-1.0, 1.0) * sign(b.y) * (smoothstep(-1.6, 0.0, d) * 1.2 - smoothstep(1.1, 0.0, abs(d + 4.6)) * 0.9), 1.0));
		vec3 c = mix(mix(VERT * 1.05, ACIER * 0.42, rec), vec3(0.20, 0.019, 0.011), smoothstep(0.6, 0.1, abs(d + 8.4)));
		met(o, mat(o, c * (0.85 + 0.3 * vn(b * 0.35)), mix(0.42, 0.60, rec), n, 1.0 - 0.4 * smoothstep(1.4, 0.0, abs(d + 5.3))), aa(d));
	}
	bague(o, e, vec2(0.0), 19.0, VERT * 1.1, 0.42, 0.0);
	bague(o, e, vec2(0.0), 12.0, LAITON, 0.77, 5.0);
	for (int i = 0; i < 4; i++) {
		float q = 0.785 + float(i) * 1.5708;
		bague(o, e, vec2(cos(q), sin(q)) * 15.4, 1.9, ACIER * 0.6, 0.66, 0.0);
	}
	bague(o, e, bm, 6.0, LAITON, 0.75, 2.2);
	bague(o, e, -ad, 8.5, LAITON, 0.76, 3.2);
	vec2 u = normalize(kq - VOLANT);
	tige(o, e, VOLANT - u * 14.0, kq, 14.0, 9.5, ACIER * 0.62, 0.70);
	bague(o, e, VOLANT, 12.0, ACIER * 0.8, 0.74, 5.0);
	vec2 r = normalize(kq - ad);
	vec2 pn = vec2(-r.y, r.x);
	float t;
	float d2 = seg(e, ad, kq, t);
	float w = 4.4 + 3.2 * sin(3.1416 * t);
	if (d2 < w + 1.0) {
		float x = clamp(dot(e - ad, pn) / w, -1.0, 1.0);
		met(o, mat(o, ACIER * 1.05, 0.84, normalize(vec3(pn * x, sqrt(max(0.03, 1.0 - x * x)))), 1.0), aa(d2 - w));
	}
	for (int i = 0; i < 2; i++) {   // têtes de bielle, leur clavette et leur coussinet
		vec2 c = i == 0 ? ad : kq;
		float s = i == 0 ? 1.0 : -1.0;
		float z = i == 0 ? 0.82 : 1.0;
		vec2 v = vec2(dot(e - c, pn), dot(e - c, r) * s);
		float dd = boite(v - vec2(0.0, 5.0 * z), vec2(9.0, 13.0) * z) - 1.5;
		if (dd < 1.0) {
			vec2 nd = abs(v.x) / 9.0 > abs(v.y - 5.0) / 13.0 ? pn * sign(v.x) : r * s * sign(v.y - 5.0);
			met(o, mat(o, ACIER * 0.85, 0.76, normalize(vec3(nd * smoothstep(-2.2, 0.0, dd), 1.0)), 1.0), aa(dd));
			float cl = boite(v - vec2(0.0, 13.0 * z), vec2(6.0, 1.6) * z);
			if (cl < 0.8) { met(o, mat(o, LAITON, 0.72, vec3(0.0, 0.0, 1.0), 1.0), aa(cl)); }
		}
		bague(o, e, c, 8.2 * z, LAITON, 0.77, 4.0 * z);
	}
}

// Transmetteur : l'aiguille de réponse, puis le levier à poignée de bois.
void levier(inout Vue o, vec2 p) {
	float s = TL.z / 60.0;
	vec2 v = (p - TL.xy) / s;
	if (length(v) >= 96.0) { return; }
	float g = AI * 0.76794 - 1.9199;
	vec2 u = vec2(sin(g), -cos(g));
	float l = dot(v, u);
	float d = max(abs(dot(v, vec2(-u.y, u.x))) - (l > 30.0 ? max(0.0, (46.0 - l) * 0.42) : 2.1), max(-l, l - 46.0));
	o.k = mix(o.k, vec3(0.016, 0.015, 0.014) + autour(o, vec3(0.0, 0.0, 1.0), 20.0) * 0.04, smoothstep(0.8, -0.8, d));
	g = (LE + TR) * 0.76794 - 1.9199;
	u = vec2(sin(g), -cos(g));
	vec2 pn = vec2(-u.y, u.x);
	l = dot(v, u);
	float t = dot(v, pn);
	float lo = dot(v - vec2(3.0, 4.0), u);   // son ombre
	o.k *= 1.0 - 0.45 * smoothstep(5.0, 1.0, abs(dot(v - vec2(3.0, 4.0), pn))) * step(0.0, lo) * smoothstep(80.0, 74.0, lo);
	float bout = (l - 70.5) / 9.5;
	float w = l < 62.0 ? mix(5.0, 3.0, l / 62.0) : 6.0 * sqrt(max(0.0, 1.0 - bout * bout));
	if (l > -2.0 && l < 80.0 && abs(t) < w + 1.0) {
		bool bois = l > 62.0;
		float x = clamp(t / max(w, 0.2), -1.0, 1.0);
		vec3 n = normalize(vec3(pn * x + u * (bois ? (l - 70.5) / 10.0 : 0.0), sqrt(max(0.03, 1.0 - x * x))));
		met(o, mat(o, bois ? vec3(0.050, 0.018, 0.010) : LAITON, bois ? 0.46 : 0.80, n, 1.0), smoothstep(w + 0.8, w - 0.6, abs(t)));
	}
	d = length(v);
	if (d < 11.0) { met(o, mat(o, d < 3.6 ? ACIER * 0.7 : LAITON, 0.78, normalize(vec3(v / 13.75, 1.0)), 1.0), smoothstep(11.0, 10.0, d)); }
}

void robinet(inout Vue o, vec2 p) {
	vec2 z = (p - VA.xy) / VA.z;
	float r = length(z);
	if (r >= 1.15) { return; }
	float at = atan(z.y, z.x);
	float q = mod(at - VT + 0.6283, 1.2566) - 0.6283;
	float x = (r - 0.88) / 0.12;
	vec3 ro = vec3(0.125, 0.011, 0.007) * (0.7 + 0.5 * vn(z * 8.0));
	float t = r * sin(q) / 0.075;
	if (r < 0.82 && abs(t) < 1.2) {
		met(o, mat(o, ro, 0.42, normalize(vec3(vec2(-sin(at - q), cos(at - q)) * clamp(t, -1.0, 1.0), 0.7)), 1.0), smoothstep(1.1, 0.9, abs(t)));
	}
	if (abs(x) < 1.15) { met(o, mat(o, ro, 0.44, normalize(vec3(z / max(r, 0.01) * clamp(x, -1.0, 1.0), sqrt(max(0.05, 1.0 - x * x)))), 1.0), smoothstep(1.1, 0.9, abs(x))); }
	if (r < 0.24) { met(o, mat(o, LAITON, 0.78, normalize(vec3(z / 0.30, 1.0)), 1.0), smoothstep(0.24, 0.21, r)); }
}

void fragment() {
	vec2 p = UV * R;
	vec2 e = (p - PV) / ES;
	vec4 m = textureLod(relief, UV, 0.0);
	Vue o;
	o.k = vec3(0.0);
	o.al = 0.0;
	float nu = mix(0.80, 1.05, smoothstep(0.3, 0.7, vn(vec2(T * 0.09, 3.0))));   // un nuage passe
	o.su = mix(vec3(1.0, 0.70, 0.46), vec3(1.0, 0.89, 0.74), smoothstep(0.3, 1.0, EN)) * smoothstep(0.12, 0.9, EN);
	// le jour de la verrière et l'ombre tournante des bras passent sur les plaques
	float pj = max(0.0, p.y - PV.y - 198.0 * ES);
	float bas = smoothstep(0.0, 30.0, pj);
	vec2 qj = vec2(p.x + pj * 0.34 - 10.0 * ES, PV.y + 192.0 * ES - pj * 0.72);
	vec2 w = (qj - WN.xy) / ES;
	vec2 f = abs(fract(vec2(w.x / 41.5 + 0.5, (w.y + WN.w / ES) / 37.0)) - 0.5);
	float oc = ombre_volant((qj - PV) / ES - VOLANT);
	float jour = smoothstep(0.47, 0.40, f.x) * smoothstep(0.47, 0.40, f.y) * (1.0 - 0.85 * oc);
	o.lw = nu * mix(1.0, 0.62 + 0.62 * jour, bas) * (p.y < TI ? 0.92 : 1.0);
	vec2 pf = (p - R * 1.02) / R.y;
	o.fu = (0.42 + 0.20 * fb(vec2(T * 2.3, 1.0), 2) + 0.10 * sin(T * 9.0) * vn(vec2(T * 3.0, 8.0))) * EN * (0.25 + 1.6 * exp(-dot(pf, pf) * 2.6));
	if (m.b < -0.5) { vitre(o, p, m.g); } else { halle(o, p, m); }
	if (m.b < 0.5) {
		volant(o, e - VOLANT);
		vec2 ex = VOLANT + vec2(cos(TH + 1.75), sin(TH + 1.75)) * 9.0;   // tige d'excentrique
		tige(o, e, ex, vec2(-101.0, 150.0 + 3.0 * sin(TH + 1.75)), 3.0, 2.2, ACIER * 0.8, 0.72);
		bague(o, e, ex, 15.0, LAITON * 0.8, 0.72, 8.0);
	}
	if (m.b < 1.5) { machine(o, e); }
	levier(o, p);
	robinet(o, p);
	{   // faisceaux de lumière, coupés par le volant
		float y = clamp((p.y - TI) / (R.y - TI), 0.0, 1.0);
		float s = (p.x + (p.y - WN.y) * 0.34 - WN.x) / WN.z;
		float am = smoothstep(1.05, 0.75, abs(s)) * (0.55 + 0.45 * smoothstep(0.35, 0.65, fract(s * 4.6 + 0.5))) * smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.30, y);
		am *= (0.35 + 0.9 * fb(p * 0.006 + vec2(T * 0.03, -T * 0.02), 3)) * 0.060 * nu * (1.0 - 0.35 * oc * bas);
		o.k += o.su * am;
		o.al = min(1.0, o.al + am * 0.5);
	}
	for (int i = 0; i < 5; i++) {
		if (VP[i].w <= 0.003) { continue; }
		vec2 v = nuage(p, VP[i], VD[i]);
		float d = min(v.x, 0.86);
		if (d <= 0.002) { continue; }
		vec3 c = mix(vec3(0.050, 0.047, 0.044), vec3(0.52, 0.46, 0.38), v.y) * (0.35 + 0.75 * nu * EN) + vec3(1.0, 0.40, 0.13) * o.fu * 0.30 * (1.0 - v.y);
		o.k = mix(o.k, c, d / (d + o.al * (1.0 - d) + 1e-4));
		o.al += d * (1.0 - o.al);
	}
	vec2 vi = UV - 0.5;
	o.k *= (1.0 - 0.75 * dot(vi, vi)) * mix(1.0, 0.40, DT);
	o.al = mix(o.al, max(o.al, 0.55), DT * step(m.b, -0.5));
	vec3 k = ton(o.k * 1.10) + (ign(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(k * o.al, o.al);
}

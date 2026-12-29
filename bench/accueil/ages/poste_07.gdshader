shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VII, à chaque image : la lumière de la lampe, des incendies et de la fusée sur le poste de commandement ; le
// cadran éclairé par la tranche, son aiguille, l'œil magique, les lampes et le bouton d'accord.
#include "poste_07.gdshaderinc"

uniform sampler2D relief : filter_linear, repeat_disable;    // hauteur, brillance, plan, creux
uniform sampler2D couleur : filter_linear, repeat_disable;
uniform sampler2D lettres : filter_linear, repeat_disable;   // rouge : ce qui s'écrit ; bleu : graduations du cadran
uniform float T;
uniform float EN;                  // le jour se fait dans l'embrasure
uniform float ACC;                 // le poste chauffe
uniform float YN;                  // hauteur de l'aiguille
uniform float OUV;                 // ombre de l'œil magique : 0 quand la station est accordée
uniform float EC;                  // lueurs des tirs
uniform float LF;                  // fusée éclairante
uniform float DT;                  // une fenêtre est ouverte
uniform vec4 BO;                   // bouton d'accord : milieu, rayon, tour
uniform vec4 LA;                   // lampe : milieu, penchée, force
uniform vec4 S1;                   // bouton choisi

const vec3 LAITON = vec3(0.55, 0.38, 0.16);

struct Jour {
	vec3 d;     // vers la lampe
	float l;    // sa force ici
	float c;    // ce qui vient de l'embrasure, et sa couleur
	vec3 cc;
};

vec3 ton(vec3 k) {
	k *= 1.12;
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	return pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
}

// Lampe à abat-jour : un cône net, une pénombre au bord.
void eclairer(inout Jour j, vec2 q, float h) {
	vec3 d = vec3(LA.xy - q, 95.0 * K - h);
	float l = length(d);
	j.d = d / l;
	vec2 ax = vec2(sin(LA.z), cos(LA.z));
	vec2 v = q - LA.xy;
	float s = dot(v, ax);
	float t = abs(dot(v, vec2(-ax.y, ax.x)));
	float cone = smoothstep(1.7, 0.45, t / (max(s, 0.0) * 0.95 + 70.0 * K)) * smoothstep(-26.0 * K, 26.0 * K, s);
	j.l = mix(0.10, 1.0, cone) * LA.w * 1.55 / (1.0 + pow(l / (215.0 * K), 1.7));
}

const vec3 LC = vec3(1.0, 0.66, 0.33);

// Couleur c sous la lumière : mate sous 0,5 de brillance, métal poli au-dessus.
vec3 mat(Jour j, vec2 p, vec3 c, float g, vec3 n, float ao) {
	float m = smoothstep(0.5, 0.75, g);
	const vec3 V = vec3(0.0, 0.0, 1.0);
	float dl = max(dot(n, j.d), 0.0);
	float sp = pow(max(dot(n, normalize(j.d + V)), 0.0), mix(10.0, 90.0, g));
	vec3 sd = normalize(vec3(EM.xy - p, 60.0 * K));
	float ds = max(dot(n, sd), 0.0);
	vec3 d = c * (LC * j.l * dl * 2.3 + j.cc * j.c * ds + (vec3(0.055, 0.062, 0.080) + vec3(0.060, 0.040, 0.022) * LA.w) * ao)
			+ LC * j.l * sp * g * (1.0 - m) + j.cc * j.c * pow(max(dot(n, normalize(sd + V)), 0.0), 30.0) * g * 0.6;
	vec3 r = reflect(-V, n);
	float en = 0.06 + 0.14 * smoothstep(-0.4, 0.7, -r.y);
	vec3 e = c * (LC * j.l * (pow(max(dot(r, j.d), 0.0), mix(4.0, 20.0, g)) * 2.6 + 0.35 * dl) + j.cc * j.c * pow(max(dot(r, sd), 0.0), 6.0) * 1.2 + en * vec3(0.25, 0.26, 0.30));
	return mix(d, e, m) * mix(0.45, 1.0, ao);
}

vec4 ecrit(vec2 p) { return textureLod(lettres, p / R, 0.0); }

// Verre du cadran, éclairé par la tranche ; l'aiguille rouge, et ce que l'on voit dans la glace.
vec3 cadran(Jour j, vec2 p, float ao) {
	vec4 u = ecrit(p);
	vec2 v = (p - VE.xy) / VE.zw;
	float dn = (p.y - YN) / K;
	float bord = exp(-pow(abs(v.x) - 1.0, 2.0) * 7.0) * 0.8 + 0.35;
	vec3 fo = vec3(0.150, 0.052, 0.012) * bord * (0.55 + 1.1 * exp(-dn * dn / 1500.0)) + vec3(0.020, 0.010, 0.005);
	fo *= 0.80 + 0.25 * fb(p * 0.02, 3) + 0.03 * sin(p.x * 1.8);
	float al = (0.62 + 0.38 * smoothstep(0.2, 0.9, EN)) * (0.96 + 0.04 * sin(T * 50.0)) * ACC;
	fo *= al;
	float la = step(abs(p.y - S1.y), S1.w) * smoothstep(34.0 * K, 14.0 * K, abs(p.y - YN));
	fo *= 1.0 - 0.55 * ecrit(p - vec2(1.5, 2.0)).r;
	float halo = 0.0;
	for (int i = 0; i < 8; i++) { halo += ecrit(p + vec2(cos(float(i) * 0.785), sin(float(i) * 0.785)) * (i % 2 == 0 ? 3.0 : 6.0) * K * 0.6).r; }
	fo = mix(fo, mix(vec3(1.02, 0.66, 0.31), vec3(2.35, 1.90, 1.28), la) * al, smoothstep(0.30, 0.62, u.r));
	fo += vec3(1.1, 0.62, 0.26) * halo * 0.014 * ACC * (1.0 + la);
	fo = mix(fo, vec3(0.80, 0.46, 0.18) * al, smoothstep(0.3, 0.6, u.b) * 0.8);
	fo *= 1.0 - smoothstep(3.2, 0.0, abs(dn - 3.4)) * 0.5;
	fo = mix(fo, vec3(2.6, 0.16, 0.07) * ACC, smoothstep(1.35, 0.35, abs(dn)) * mix(0.35, 1.0, 1.0 - smoothstep(0.25, 0.5, u.r)));
	fo += vec3(1.0, 0.09, 0.03) * exp(-abs(dn) / 5.0) * 0.16 * ACC;
	vec2 w = (p - VE.xy) / K;
	float re = smoothstep(0.0, 0.03, abs(fract((w.x * 0.8 + w.y * 0.35) / 170.0 + 0.2) - 0.5) - 0.36);
	vec3 rf = vec3(0.30, 0.36, 0.46) * 0.028 * re * (1.0 + EC * 8.0 + LF * 3.0) * smoothstep(1.0, -0.6, v.y);
	float hl = length((p - vec2(mix(VE.x, LA.x, 0.10), VE.y - VE.w * 0.80)) / K / vec2(30.0, 9.0));
	rf += vec3(1.0, 0.72, 0.42) * LA.w * 0.07 * exp(-hl * hl * 1.2);
	float raie = smoothstep(0.985, 1.0, vn(vec2(w.x * 0.9 + w.y * 0.25, w.y * 0.015))) * 0.04;
	return fo * mix(0.4, 1.0, ao) + rf + raie * j.l * vec3(1.0, 0.8, 0.6);
}

// Les lampes : ampoule, plaque, filament qui rougeoie.
vec3 lampes(vec2 p, float ao) {
	vec2 v = (p - TU.xy) / K;
	vec2 b = TU.zw / K;
	float n = b.x > 40.0 ? 3.0 : 2.0;
	float pas = b.x * 2.0 / n;
	float i = floor((v.x + b.x) / pas);
	vec2 t = vec2(v.x + b.x - (i + 0.5) * pas, v.y);
	float r = min(pas * 0.40, 14.0);
	float d = boite(t - vec2(0.0, b.y * 0.40), vec2(0.0, b.y)) - r;
	float f = (0.78 + 0.07 * sin(T * 3.0 + i * 2.0) + 0.10 * vn(vec2(T * 8.0, i * 7.0))) * ACC;
	float dans = smoothstep(0.6, -0.6, d);
	float plaque = dans * step(abs(t.x), r * 0.52) * step(-b.y * 0.42, t.y);
	vec3 c = mix(vec3(0.014, 0.010, 0.008), vec3(0.030, 0.030, 0.032) * (1.0 + 1.6 * smoothstep(0.0, 1.0, 1.0 - abs(t.x) / 5.0)), plaque);
	c += dans * f * (vec3(1.0, 0.30, 0.05) * exp(-abs(t.x) / 3.2) * smoothstep(-b.y * 0.65, -b.y * 0.30, t.y) * 0.62
			+ vec3(3.2, 1.30, 0.36) * smoothstep(1.5, 0.2, abs(abs(t.x) - 1.9)) * smoothstep(-b.y * 0.50, -b.y * 0.38, t.y) * 0.9);
	c += vec3(1.0, 0.34, 0.08) * 0.10 * exp(-max(d, 0.0) / 7.0) * f;
	c += dans * vec3(0.45, 0.47, 0.50) * smoothstep(-b.y * 0.52, -b.y * 0.72, t.y) * 0.10;
	c += smoothstep(2.6, 0.4, abs(d + 1.0)) * dans * vec3(0.55, 0.50, 0.44) * (0.10 + 0.25 * smoothstep(0.0, -1.0, t.x / r));
	return c * mix(0.35, 1.0, ao);
}

// Œil magique : son ombre se referme quand la station est accordée.
vec3 oeil(Jour j, vec2 p) {
	vec2 v = (p - OE.xy) / OE.z;
	float r = length(v);
	float a = abs(atan(v.x, v.y));
	float om = OUV * 1.5 + 0.06;
	float fa = smoothstep(0.94, 0.88, r) * smoothstep(0.34, 0.40, r);
	vec3 vert = vec3(0.10, 1.15, 0.34) * (1.3 - 0.45 * r) * (0.92 + 0.08 * sin(T * 50.0)) * ACC;
	vec3 k = vec3(0.006, 0.012, 0.008) + vert * fa * (mix(0.05, 1.0, smoothstep(om - 0.05, om + 0.05, a)) + 0.63 * exp(-abs(a - om) / 0.06));
	k = mix(k, vec3(0.012) + LC * j.l * 0.05 * pow(max(0.0, 1.0 - length(v - vec2(-0.1, -0.12)) * 3.0), 2.0), smoothstep(0.36, 0.32, r));
	return k + vec3(0.8, 0.9, 1.0) * 0.10 * smoothstep(0.22, 0.0, length((v - vec2(-0.38, -0.48)) / vec2(1.0, 0.6)));
}

// Bouton d'accord : bakélite cannelée, un filet de laiton, un repère.
void bouton(Jour j, vec2 p, inout vec3 k) {
	vec2 v = (p - BO.xy) / BO.z;
	float r = length(v);
	if (r >= 1.35) { return; }
	k *= 1.0 - 0.62 * smoothstep(1.28, 0.86, length(v - vec2(5.0, 9.0) * K / BO.z)) * smoothstep(0.96, 1.04, r);
	if (r >= 1.03) { return; }
	float a = atan(v.y, v.x) - BO.w;
	vec2 e = v / max(r, 0.01);
	vec2 tg = vec2(-e.y, e.x);
	vec3 n = r > 0.80 ? normalize(vec3(e * 0.85 + tg * cos(a * 30.0) * 0.55, 0.55)) : (r > 0.72 ? normalize(vec3(e * 1.2, 0.6)) : normalize(vec3(e * 0.10 * r, 1.0)));
	float repere = step(abs(sin(a) * r), 0.030) * step(0.0, cos(a)) * step(0.28, r) * step(r, 0.70);
	bool filet = r > 0.665 && r < 0.72;
	vec3 c = r > 0.72 ? vec3(0.050, 0.017, 0.010) : (filet ? LAITON : vec3(0.062, 0.022, 0.013) * (1.0 + 0.5 * fb(v * vec2(5.0, 2.0) + 9.0, 3)));
	k = mix(k, mat(j, p, mix(c, vec3(0.75, 0.68, 0.52), repere), filet ? 0.8 : 0.46, n, 1.0), smoothstep(1.03, 0.98, r));
}

// La lampe suspendue, son fil, son ampoule et la poussière dans sa lumière. a : ce qu'elle cache de l'embrasure.
void suspendre(Jour j, vec2 p, inout vec3 k, inout float a) {
	vec2 ax = vec2(sin(LA.z), cos(LA.z));
	vec2 v = p - LA.xy;
	vec2 t = vec2(dot(v, vec2(ax.y, -ax.x)), dot(v, ax)) / K;
	float f = smoothstep(0.9, 0.2, abs(t.x)) * step(t.y, -30.0) * step(TI, p.y);
	k = mix(k, vec3(0.006) + vec3(0.02) * LA.w, f);
	a = max(a, f);
	float w = t.y < -22.0 ? mix(5.0, 9.0, smoothstep(-34.0, -22.0, t.y)) : mix(9.0, 42.0, pow(smoothstep(-22.0, 1.0, t.y), 0.72));
	float d = max(abs(t.x) - w, max(t.y - 1.0, -t.y - 34.0));
	if (d < 1.0) {
		float x = clamp(t.x / w, -1.0, 1.0);
		const vec3 VERT = vec3(0.014, 0.050, 0.032);
		vec3 q = VERT * (j.cc * j.c * 2.0 + vec3(0.05)) + vec3(0.55, 0.62, 0.72) * pow(max(0.0, 1.0 - abs(x + 0.42) * 3.2), 3.0) * (0.05 + j.c * 0.5) + VERT * LA.w * 0.25 + VERT * sqrt(1.0 - x * x) * 0.15;
		float m = smoothstep(0.6, -0.4, d);
		k = mix(k, q, m);
		a = max(a, m);
	}
	float bu = length(vec2(t.x, (t.y - 1.0) * 1.9));
	float am = 3.6 * exp(-bu * bu / 120.0) * step(0.2, t.y + 1.5) + smoothstep(43.0, 39.0, abs(t.x)) * smoothstep(3.5, 0.5, abs(t.y - 1.2)) * 2.0;
	k += vec3(1.0, 0.72, 0.38) * LA.w * am;
	a = max(a, clamp(am * LA.w, 0.0, 1.0));
	float s = t.y;
	float cone = smoothstep(1.05, 0.3, abs(t.x) / (max(s, 0.0) * 0.80 + 42.0)) * smoothstep(0.0, 14.0, s) * exp(-max(s, 0.0) / 210.0);
	k += vec3(1.0, 0.64, 0.32) * LA.w * cone * (0.030 + 0.045 * fb(vec2(t.x * 0.02 + T * 0.05, s * 0.02 - T * 0.04), 4));
}

void fragment() {
	vec2 p = UV * R;
	vec4 m = textureLod(relief, UV, 0.0);
	float lv = m.b;
	Jour j;
	j.cc = vec3(0.30, 0.42, 0.62) + vec3(1.0, 0.62, 0.34) * LF * 4.0 + vec3(1.0, 0.55, 0.22) * EC * 5.0;
	j.c = EN * 0.20 * exp(-length(max(abs(p - EM.xy) - EM.zw, vec2(0.0))) / K / 46.0);
	eclairer(j, p, m.r);
	vec3 k = vec3(0.0);
	float a = 1.0;
	if (lv < -0.5) {
		a = 0.0;
	} else {
		vec2 x = vec2(1.0, 0.0);
		vec2 g = 0.5 * vec2(textureLod(relief, (p + x) / R, 0.0).r - textureLod(relief, (p - x) / R, 0.0).r, textureLod(relief, (p + x.yx) / R, 0.0).r - textureLod(relief, (p - x.yx) / R, 0.0).r);
		vec3 c = textureLod(couleur, UV, 0.0).rgb;
		vec4 u = ecrit(p);
		vec3 n = normalize(vec3(-g, 1.0));
		bool etiquette = boite(p - IN.xy, IN.zw) < 0.0;
		if (p.y < TI) {   // titre peint au pochoir sur le béton
			c = mix(c, vec3(1.25, 1.18, 1.02), smoothstep(0.3, 0.6, u.r) * smoothstep(0.12, 0.40, fb(p * 0.22 / K, 4) + 0.14) * 0.93);
		}
		if (lv > 3.5 && lv < 4.5) {
			k = cadran(j, p, m.a);
		} else if (lv > 4.5 && lv < 5.5) {
			k = lampes(p, m.a);
		} else if (lv > 5.5) {
			k = oeil(j, p);
		} else {
			k = mat(j, p, c, m.g, n, m.a);
			if (p.y < TI) { k += vec3(0.085, 0.078, 0.066) * smoothstep(0.3, 0.6, u.r) * EN; }
			if (etiquette) { k += c * vec3(1.0, 0.74, 0.44) * 1.05 * ACC * (0.75 + 0.25 * m.a); }
			vec2 lu = (p - OE.xy) / K;   // l'œil et le cadran éclairent un peu la façade
			if (lv > 2.5) { k += c * (vec3(0.10, 1.15, 0.34) * 0.35 * exp(-length(lu) / 16.0) + vec3(1.0, 0.36, 0.08) * 0.22 * exp(-max(boite(p - VE.xy, VE.zw), 0.0) / K / 14.0)) * ACC; }
		}
		if (lv > 2.5) { bouton(j, p, k); }
	}
	if (p.x > EM.x - EM.z * 1.4 || p.y > EM.y) { suspendre(j, p, k, a); }
	vec2 q = UV - 0.5;
	float ombre = (1.0 - DT * 0.45) * (1.0 - 0.62 * dot(q, q));
	k = ton(max(k, vec3(0.0)) * ombre);
	// Dehors, la lampe et sa poussière s'ajoutent à la ville ; ailleurs, le décor la cache.
	COLOR = vec4(k + (ign(FRAGCOORD.xy + fract(T) * 57.0) - 0.5) / 255.0 * a, max(a, lv < -0.5 ? DT * 0.45 : 0.0));
}

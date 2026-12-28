shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge VI, calculé une fois : la halle des machines. Murs de brique noircie, verrière encrassée, bâti de fonte,
// cylindre cerclé de laiton, plaques de commande, transmetteur d'ordres.
// Sortie 0 : hauteur, brillance (ou crasse du verre), plan (-1 verre, 0 mur, 1 bâti, 2 devant), creux. Sortie 1 : couleur.
#include "halle_06.gdshaderinc"

uniform int sortie = 0;
uniform vec4 PL[7];                // six plaques et l'étiquette : milieu, demi-côtés

const vec3 ACIER = vec3(0.42, 0.42, 0.41);
const vec3 TUYAU = vec3(0.036, 0.020, 0.014);

struct Relief {
	float h;
	float g;
	float lv;
	float ao;
	vec3 c;
};

// Pose une pièce : d au bord, hauteur hh, arête adoucie sur ch.
void pose(inout Relief m, float d, float hh, float ch, vec3 c, float g, float lv) {
	float s = smoothstep(0.65, -0.65, d);
	m.ao *= 1.0 - 0.55 * exp(-max(d, 0.0) / 7.0) * (1.0 - s);
	if (s <= 0.0) { return; }
	m.h = mix(m.h, hh + ch * (clamp(-d / ch, 0.0, 1.0) - 1.0), s);
	m.c = mix(m.c, c, s);
	m.g = mix(m.g, g, s);
	if (s > 0.5) {
		m.lv = lv;
		m.ao = mix(m.ao, 1.0 - 0.35 * exp(d / 2.5), s);
	}
}

void rivet(inout Relief m, vec2 q, float r, vec3 c) {
	float d = length(q) - r;
	float s = smoothstep(0.5, -0.5, d);
	m.ao *= 1.0 - 0.45 * exp(-max(d, 0.0) / 2.0) * (1.0 - s);
	m.h += rond(length(q), r) * 0.85 * s;
	m.c = mix(m.c, c, s);
}

void mur(inout Relief m, vec2 p) {
	float k = ES;
	vec2 b = vec2(p.x / (31.0 * k), p.y / (10.5 * k));
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 f = fract(b);
	float joint = min(min(f.x, 1.0 - f.x) * 31.0, min(f.y, 1.0 - f.y) * 10.5);
	float s = smoothstep(0.5, 1.5, joint + 0.5 * vn(p * 0.4));
	m.c = mix(vec3(0.040, 0.034, 0.030), mix(vec3(0.098, 0.036, 0.022), vec3(0.050, 0.024, 0.019), h2(floor(b))), s) * (0.55 + 0.7 * fb(p * 0.35 / k, 3));
	m.c *= mix(0.25, 1.0, smoothstep(0.30, 0.72, fb(p * 0.011 / k + 3.0, 4)));
	m.h = s * 1.6 * k + 1.1 * vn(p * 0.8 / k);
	m.g = 0.05;
}

void verriere(inout Relief m, vec2 p) {
	float k = ES;
	vec2 w = (p - WN.xy) / k;
	vec2 b = WN.zw / k;
	float arc = b.y - 26.0 * (w.x / b.x) * (w.x / b.x);
	float d = max(abs(w.x) - b.x, max(-w.y - arc, w.y - b.y));
	pose(m, (d - 7.0) * k, 3.0 * k, 2.0 * k, FER * 1.1, 0.32, 0.0);
	if (d >= 0.0) { return; }
	vec2 g = vec2(w.x / 41.5 + 0.5, (w.y + b.y) / 37.0);
	vec2 f = fract(g);
	float bois = min(min(f.x, 1.0 - f.x) * 41.5, min(f.y, 1.0 - f.y) * 37.0);
	float z = h2(floor(g) + 7.0);   // chaque carreau a sa crasse
	float cr = 0.20 + 0.42 * exp(-bois / 5.5) + 0.40 * smoothstep(0.40, 0.85, fb(w * 0.045 + z * 9.0, 4)) + 0.12 * vn(vec2(w.x * 0.7, w.y * 0.05) + z * 30.0);
	cr += z < 0.09 ? 0.42 : (z > 0.86 ? -0.14 : 0.0);
	m.h = 0.0;
	m.g = clamp(cr, 0.08, 0.96);
	m.lv = -1.0;
	m.c = mix(vec3(0.020, 0.016, 0.012), vec3(0.040, 0.031, 0.021), vn(w * 0.2));
	m.ao = 1.0;
	pose(m, (bois - 1.55) * k, 3.4 * k, 1.6 * k, FER * 0.85, 0.30, 0.0);
	if (d > -3.0) { pose(m, (d + 1.5) * k, 3.0 * k, 1.5 * k, FER, 0.3, 0.0); }
}

// Conduite de vapeur : du cylindre au transmetteur, puis au sol.
void conduite(inout Relief m, vec2 p, float yb) {
	float k = ES;
	const float r = 8.5;
	float x = (p.x - TL.x) / k;
	float y0 = PV.y + (yb + 21.0) * k;
	vec3 c = TUYAU * (0.8 + 0.5 * fb(p * 0.09, 3));
	if (p.y > y0 - r * k) {
		pose(m, (abs(x) - r) * k, rond(x, r) * k + 3.0 * k, 0.8 * k, c, 0.34, 1.0);
		for (int i = 0; i < 2; i++) {
			float yf = i == 0 ? TL.y + TL.z + 22.0 : VA.y + VA.z + 15.0;
			pose(m, boite(vec2(x, (p.y - yf) / k), vec2(13.5, 3.2)) * k, rond(x, 13.5) * k + 4.0 * k, k, FER, 0.35, 1.0);
		}
	}
	float y = (p.y - y0) / k;
	if (p.x > PV.x - 148.0 * k && p.x < TL.x + r * k) { pose(m, (abs(y) - r) * k, rond(y, r) * k + 2.0 * k, 0.8 * k, c, 0.34, 1.0); }
}

void piles(inout Relief m, vec2 e, float yb) {
	float k = ES;
	if (e.y >= yb + 8.0) { return; }
	for (int i = 0; i < 2; i++) {
		float x = e.x - (i == 0 ? -197.0 : 197.0);
		float d = abs(x) - 9.5;
		pose(m, d * k, (rond(x, 9.5) + 6.0) * k, 0.8 * k, VERT * 0.9, 0.40, 1.0);
		if (d < 0.0) { m.h += 0.75 * k * cos(asin(clamp(x / 9.5, -1.0, 1.0)) * 11.0); }   // cannelures
		for (int j = 0; j < 3; j++) {
			float y = e.y - (j == 0 ? 6.0 : (j == 1 ? 13.0 : yb - 6.0));
			pose(m, boite(vec2(x, y), vec2(13.0, 2.4)) * k, (rond(x, 13.0) + 8.0) * k, 1.2 * k, j == 1 ? LAITON * 0.8 : VERT * 0.9, j == 1 ? 0.7 : 0.4, 1.0);
		}
	}
}

void chevalet(inout Relief m, vec2 e, float yb) {
	float k = ES;
	if (e.y <= -4.0 || e.y >= yb) { return; }
	for (int i = 0; i < 2; i++) {
		float sg = i == 0 ? -1.0 : 1.0;
		float t;
		float d = seg(e, vec2(sg * 9.0, 4.0), vec2(sg * 47.0, yb), t);
		float l = mix(6.0, 8.5, t);
		d -= l;
		vec2 dr = normalize(vec2(sg * 38.0, yb - 4.0));
		float x = dot(e - vec2(sg * 9.0, 4.0), vec2(-dr.y, dr.x));
		pose(m, d * k, (rond(x, l) + 7.0) * k, 0.8 * k, VERT, 0.42, 1.0);
		if (abs(abs(x) - 3.4) < 0.55 && d < 0.0) { m.c = mix(m.c, vec3(0.18, 0.017, 0.010), 0.9); }   // filet rouge
		for (int j = 0; j < 2; j++) {
			pose(m, boite(vec2(x, (t - (j == 0 ? 0.10 : 0.95)) * yb), vec2(mix(8.5, 11.5, t), 2.2)) * k, (rond(x, 12.0) + 8.0) * k, k, VERT * 1.1, 0.42, 1.0);
		}
	}
	vec2 v = vec2(e.x, e.y - 104.0);
	float an = length(v);
	pose(m, (abs(an - 19.0) - 3.0) * k, (rond(an - 19.0, 3.0) + 8.0) * k, 0.8 * k, VERT, 0.42, 1.0);
	for (int i = 0; i < 4; i++) {
		float g = 0.785 + float(i) * 1.5708;
		vec2 u = vec2(cos(g), sin(g));
		float s = dot(v, u);
		if (s > 0.0 && s < 18.0) { pose(m, (abs(dot(v, vec2(-u.y, u.x))) - 1.7) * k, 8.0 * k, 1.2 * k, VERT, 0.42, 1.0); }
	}
	pose(m, boite(e - vec2(0.0, 72.0), vec2(26.0, 2.6)) * k, 11.0 * k, 1.6 * k, VERT, 0.42, 1.0);
	pose(m, boite(e - vec2(0.0, 136.0), vec2(39.0, 3.0)) * k, 11.0 * k, 1.6 * k, VERT, 0.42, 1.0);
}

// Cylindre : douves d'acajou cerclées de laiton, plateaux boulonnés ; boîte à tiroir ; socle du régulateur.
void cylindre(inout Relief m, vec2 e, float yb) {
	float k = ES;
	vec2 c = e - vec2(-148.0, 132.0);
	const float r = 31.0;
	pose(m, boite(c, vec2(r, 40.0)) * k, (rond(c.x, r + 1.0) + 8.0) * k, 0.8 * k, vec3(0.20, 0.080, 0.040), 0.36, 1.0);
	if (abs(c.x) < r && abs(c.y) < 40.0) {
		float u = asin(clamp(c.x / r, -1.0, 1.0)) * r / 6.4;
		float f = fract(u);
		m.c = mix(vec3(0.125, 0.044, 0.020), vec3(0.055, 0.020, 0.011), fb(vec2(floor(u) * 9.0 + c.x * 0.35, c.y * 0.045), 3)) * (0.8 + 0.4 * h2(vec2(floor(u), 2.0)));
		float j = min(f, 1.0 - f) * 6.4;
		m.h -= 1.1 * k * smoothstep(0.9, 0.0, j);
		m.c *= mix(0.35, 1.0, smoothstep(0.0, 0.8, j));
		for (int i = 0; i < 3; i++) {
			float y = c.y - (float(i) - 1.0) * 27.0;
			if (abs(y) < 3.1) {
				m.h += 1.3 * k * min(1.0, (3.1 - abs(y)) / 1.2);
				m.c = LAITON * (0.75 + 0.35 * vn(vec2(c.x * 0.1, y)));
				m.g = 0.78;
			}
		}
	}
	for (int i = 0; i < 2; i++) {
		float y = c.y - (i == 0 ? -44.0 : 45.0);
		float d = boite(vec2(c.x, y), vec2(37.0, 4.2));
		pose(m, d * k, (rond(c.x, 38.0) + 9.0) * k, 1.3 * k, ACIER * 0.55, 0.66, 1.0);
		if (d < 0.0) {
			for (int j = 0; j < 7; j++) { rivet(m, vec2(c.x - 36.0 * sin((float(j) - 3.0) * 0.43), y - (i == 0 ? -3.6 : 3.6)) * k, 2.0 * k, ACIER * 0.5); }
		}
	}
	pose(m, boite(c - vec2(0.0, -52.0), vec2(8.5, 5.0)) * k, (rond(c.x, 9.0) + 26.0) * k, 1.4 * k, LAITON, 0.76, 1.0);
	vec2 v = e - vec2(-105.0, 140.0);
	float t = boite(v, vec2(10.0, 30.0));
	pose(m, t * k, 20.0 * k, 2.2 * k, VERT, 0.42, 1.0);
	if (t < 0.0) {
		m.h -= 1.5 * k * smoothstep(1.0, -1.0, boite(v, vec2(6.0, 25.5)));
		for (int i = 0; i < 8; i++) { rivet(m, (v - vec2(i % 2 == 0 ? -8.0 : 8.0, -24.0 + float(i / 2) * 16.0)) * k, 1.5 * k, FER * 2.0); }
	}
	pose(m, boite(e - vec2(-105.0, 106.0), vec2(4.0, 5.0)) * k, 22.0 * k, k, LAITON, 0.75, 1.0);
	pose(m, boite(e - vec2(-66.0, yb - 9.0), vec2(8.0, 10.0)) * k, 16.0 * k, 2.0 * k, VERT, 0.42, 1.0);
	pose(m, boite(e - vec2(-66.0, yb - 21.0), vec2(4.5, 4.0)) * k, 18.0 * k, 1.2 * k, LAITON, 0.75, 1.0);
}

void poutre(inout Relief m, vec2 e, float yb) {
	float k = ES;
	float y = e.y - yb - 6.0;
	float d = max(abs(y) - 7.0, abs(e.x) - 212.0);
	pose(m, d * k, 15.0 * k, 1.6 * k, FER * 1.15, 0.36, 1.0);
	if (d < 0.0) {
		m.h -= 2.2 * k * smoothstep(4.4, 3.4, abs(y));
		rivet(m, vec2(mod(e.x + 500.0, 17.0) - 8.5, y) * k, 2.1 * k, FER * 1.5);
	}
}

// Fonte moulurée, tout en haut : le titre y est coulé en relief.
void entablement(inout Relief m, vec2 p) {
	float k = ES;
	float y = TI - p.y;
	if (y <= -1.0) { return; }
	pose(m, -y, 20.0 * k, 2.0, FER * 0.9, 0.34, 2.0);
	float z = y / k;
	m.h += k * (2.4 * smoothstep(4.0, 2.6, abs(z - 4.0)) + 1.5 * smoothstep(1.5, 0.6, abs(z - 10.5)));
	m.h -= 1.6 * k * smoothstep(13.0, 14.5, z);
	if (abs(z - 4.0) < 2.8) { m.c = mix(m.c, VERT * 1.1, 0.9); }
	vec2 q = vec2(mod(p.x, 24.0 * k) - 12.0 * k, (z - 4.0) * k);
	if (length(q) < 4.0 * k) { rivet(m, q, 2.0 * k, FER * 1.6); }
}

void plaque(inout Relief m, vec2 p, vec4 b, bool etiquette) {
	vec2 q = p - b.xy;
	float d = max(boite(q, b.zw), 7.0 - length(abs(q) - b.zw));   // angles rentrants
	if (!etiquette) {   // deux fers la portent
		float x = abs(q.x) - b.z + 20.0;
		if (abs(x) < 7.0 && abs(q.y) < b.w + 9.0) { pose(m, abs(x) - 5.0, 8.0, 1.5, FER * 0.8, 0.3, 1.0); }
	}
	if (d > 14.0) { return; }
	if (etiquette) {
		pose(m, d, 14.0, 2.0, vec3(0.44, 0.40, 0.32), 0.42, 2.0);
		if (d < 0.0) {
			float ec = smoothstep(0.66, 0.76, fb(p * 0.10 + 4.0, 4) * 0.80 + 0.42 * exp(d / 2.4));   // émail écaillé
			m.c = mix(m.c * (0.86 + 0.2 * fb(p * 0.03, 3)), vec3(0.10, 0.045, 0.022), ec);
			m.h -= 0.9 * ec;
			m.g = mix(m.g, 0.08, ec);
			m.c = mix(m.c, vec3(0.03, 0.045, 0.075), smoothstep(0.4, -0.4, abs(d + 4.0) - 0.5) * (1.0 - ec));
		}
		return;
	}
	pose(m, d, 17.0, 2.2, vec3(0.0125, 0.0145, 0.0140) * (0.8 + 0.4 * fb(p * 0.05, 3)), 0.36, 2.0);
	if (d < 0.0) {
		float f = abs(d + 5.2) - 1.0;   // filet de laiton
		m.h += 1.5 * smoothstep(0.9, -0.6, f) + 0.45 * (vn(p * 1.3) - 0.5);
		if (f < 0.4) {
			m.c = mix(m.c, LAITON * 0.85, smoothstep(0.4, -0.4, f));
			m.g = 0.72;
		}
	}
	for (int j = 0; j < 2; j++) {
		vec2 v = q - vec2((j == 0 ? -1.0 : 1.0) * (b.z - 13.0), 0.0);
		if (length(v) < 4.6) {
			rivet(m, v, 3.7, LAITON * 0.9);
			m.g = 0.74;
			m.h -= 1.4 * smoothstep(0.8, 0.3, abs(v.x * 0.6 + v.y * (j == 0 ? 0.8 : -0.8)));   // fente de la vis
		}
	}
}

void transmetteur(inout Relief m, vec2 p) {
	float k = ES;
	vec2 q = p - TL.xy;
	float d = length(q);
	float r = TL.z;
	float s = r / 60.0;
	pose(m, d - r - 5.0 * s, 16.0 * k, 3.0 * s, VERT * 0.9, 0.42, 2.0);
	pose(m, abs(d - r) - 4.6 * s, 20.0 * k + rond(d - r, 4.6 * s), 0.6, LAITON, 0.78, 2.0);
	if (d < r - 4.0 * s) {
		float cr = smoothstep(0.70, 0.78, fb(q * 0.055 / s + 8.0, 4) + 0.20 * smoothstep(r - 12.0 * s, r - 4.0 * s, d));
		m.lv = 2.0;
		m.ao = mix(0.55, 1.0, smoothstep(0.0, 9.0 * s, r - 4.0 * s - d));
		m.c = mix(vec3(0.46, 0.42, 0.33) * (0.80 + 0.26 * fb(q * 0.03 / s, 3)), vec3(0.14, 0.07, 0.035), cr * 0.8);
		m.h = 15.0 * k - cr * 0.6;
		m.g = 0.40;
	}
	pose(m, d - 13.0 * s, 19.0 * k, 3.0 * s, LAITON, 0.76, 2.0);
}

void fragment() {
	vec2 p = UV * R;
	vec2 e = (p - PV) / ES;
	const float yb = 184.0;
	Relief m;
	m.h = 0.0;
	m.g = 0.1;
	m.lv = 0.0;
	m.ao = 1.0;
	m.c = vec3(0.0);
	mur(m, p);
	verriere(m, p);
	m.c *= mix(1.0, 0.62, smoothstep(yb, yb + 30.0, e.y));   // la fosse, sous le bâti
	conduite(m, p, yb);
	piles(m, e, yb);
	chevalet(m, e, yb);
	cylindre(m, e, yb);
	poutre(m, e, yb);
	entablement(m, p);
	for (int i = 0; i < 7; i++) {
		if (PL[i].z > 0.0) { plaque(m, p, PL[i], i == 6); }
	}
	transmetteur(m, p);
	m.c *= 0.82 + 0.36 * fb(p * 0.6 / ES, 2);
	COLOR = sortie == 0 ? vec4(m.h, m.g, m.lv, m.ao) : vec4(m.c, 1.0);
}

// Paysages de l'accueil : planches calculées lumière par lumière (a : soleil ou lune, et découpe du
// ciel ; b : ciel ; c : feux et lampes ; d : profondeur, eau, herbe), rejouées à chaque image avec
// un ciel, des nuages, une brume et de la vie. Chaque âge définit ses constantes, inclut ce
// fichier, écrit ciel(), eclairer(), air() et devant(), puis inclut paysage_corps.gdshaderinc.
// e : place dans le paysage, en hauteurs d'image, l'horizon en 0 ; Z : distance en mètres.

uniform vec2 R;                    // taille du cadre
uniform vec2 C0;                   // horizon dans ce cadre
uniform float S;                   // une unité de paysage
uniform float T;                   // secondes
uniform vec2 CAM;
uniform float PXL = 600.0;         // points d'écran par unité
uniform float EN = 1.0;            // apparition
uniform vec4 EV = vec4(0.0, 0.0, 99.0, 0.0);   // dernier clic : place, âge en secondes
uniform sampler2D tA : filter_linear, repeat_disable;
uniform sampler2D tB : filter_linear, repeat_disable;
uniform sampler2D tC : filter_linear, repeat_disable;
uniform sampler2D tD : filter_linear, repeat_disable;
uniform sampler2D tL : filter_linear_mipmap, repeat_disable;
uniform sampler2D tN : filter_linear, repeat_enable;
const float F = 2.2;

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * 2.3283064e-10;
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(tN, (i + f + 0.5) / 256.0, 0.0).r;
}

float fb(vec2 p, int o) {
	float a = 0.5;
	float s = 0.0;
	float t = 0.0;
	for (int i = 0; i < o; i++) {
		s += a * vn(p);
		t += a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 17.3;
		a *= 0.5;
	}
	return s / t;
}

mat2 ro(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
float ign(vec2 c) { return fract(52.9829189 * fract(dot(c, vec2(0.06711056, 0.00583715)))); }

vec3 ton(vec3 k) {
	k = (k * (2.51 * k + 0.03)) / (k * (2.43 * k + 0.59) + 0.14);
	return pow(clamp(k, vec3(0.0), vec3(1.0)), vec3(0.4545));
}

vec2 uvP(vec2 e) { return vec2((e.x + 1.7) / 3.4, (e.y + 0.6) / 1.8); }
float nue(vec2 w, int o) { return fb(w + 0.60 * vec2(fb(w * 1.7 + 3.1, 3), fb(w * 1.7 + 9.7, 3)), o); }
vec2 sur(vec3 P) { return vec2(F * P.x, F * (HC - P.y)) / P.z; }

// Lutin : v dans la case (0..1), g la grille, n le numéro d'image, k l'exposition.
vec4 lut(vec2 v, vec2 g, float n, float k, float lod) {
	if (v.x < 0.0 || v.y < 0.0 || v.x > 1.0 || v.y > 1.0) { return vec4(0.0); }
	vec4 t = textureLod(tL, (vec2(mod(n, g.x), floor(n / g.x)) + clamp(v, vec2(0.004), vec2(0.996))) / g, min(lod, 2.0));
	return vec4(t.rgb * t.rgb * k, t.a);
}

// Panache : d mesuré depuis la bouche, y vers le haut ; rend densité et éclairement.
vec2 panache(vec2 d, float h, float w0, float vent, float v, float g) {
	if (d.y < -w0 * 2.0 || d.y > h * 1.05) { return vec2(0.0); }
	float y = max(d.y, 0.0) / h;
	float c = vent * h * pow(y, 1.45);
	float w = w0 + h * (0.055 * sqrt(y) + 0.13 * y);
	float ux = (d.x - c) / w;
	float tt = T * v;
	vec2 q = vec2(d.x - c * 0.8, d.y) / (h * 0.13);
	float n = fb(vec2(q.x, q.y - tt) + g * 7.0 + 0.8 * vec2(vn(q * 0.7 + vec2(3.0, -tt * 0.6)), 0.0), 5);
	float a = smoothstep(1.05, 0.10, abs(ux) + (n - 0.5) * 2.1) * smoothstep(-w0 * 1.5, w0 * 0.5, d.y) * pow(max(1.0 - y, 0.0), 0.8);
	float m = fb(vec2(q.x + 0.35, q.y - tt) + g * 7.0 + 0.8 * vec2(vn(q * 0.7 + vec2(3.35, -tt * 0.6)), 0.0), 4);
	return vec2(clamp(a * 1.25, 0.0, 1.0), clamp(0.5 + (n - m) * 2.6 - ux * 0.24, 0.0, 1.35));
}

float oiseau(vec2 v, float ph) {
	float b = 0.42 * sin(ph) + 0.12;
	float x = abs(v.x);
	float y = -v.y - b * x * (1.6 - x * 0.55) + 0.06;
	return smoothstep(0.20, 0.02, abs(y) - 0.11 * (1.0 - x)) * step(x, 1.0) + smoothstep(0.17, 0.08, length(v * vec2(1.0, 0.8)));
}

float vol(vec2 e, vec2 c, float s, float n, float g) {
	float a = 0.0;
	for (float i = 0.0; i < n; i++) {
		vec2 q = c + vec2((h1(i + g) - 0.5) * 2.0, (h1(i * 3.0 + g) - 0.5) * 0.8) * s * 7.0 + vec2(sin(T * 0.5 + i * 2.0), cos(T * 0.43 + i * 1.7)) * s * 1.2;
		vec2 v = (e - q) / (s * (0.75 + 0.5 * h1(i + 9.0)));
		if (abs(v.x) < 1.1 && abs(v.y) < 1.1) { a = max(a, oiseau(v, T * (8.0 + 2.0 * h1(i)) + i * 1.7)); }
	}
	return a;
}

float grain(vec2 e, float ech, vec2 v, float r, float seuil) {
	vec2 g = e * ech - v * T;
	vec2 i = floor(g);
	vec2 c = (vec2(h2(i + 17.0), h2(i + 31.0)) - 0.5) * 0.7;
	return smoothstep(r, r * 0.2, length(fract(g) - 0.5 - c)) * step(seuil, h2(i + 3.0));
}

float etoiles(vec2 e, float d) {
	vec2 g = e * d;
	vec2 i = floor(g);
	float h = h2(i + 400.0);
	vec2 f = fract(g) - 0.5 - (vec2(h2(i + 417.0), h2(i + 431.0)) - 0.5) * 0.7;
	float rf = max(0.022, d * (0.75 + 0.6 * h2(i + 443.0)) / PXL);
	return step(0.74, h) * exp(-dot(f, f) / (rf * rf)) * (0.10 + 1.5 * pow(h2(i + 443.0), 7.0)) * (0.75 + 0.25 * sin(T * (2.0 + 4.0 * h2(i + 7.0)) + h * 40.0));
}

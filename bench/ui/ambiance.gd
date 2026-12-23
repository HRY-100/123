extends RefCounted
## Couleurs et image de la difficulté : une planète et l'ombre qui passe devant elle.
## difficulte : 0 facile (presque pleine, lumière d'aube), 1 normale (croissant bleu), 2 difficile
## (éclipse totale, anneau rouge) ; les valeurs entre deux donnent le passage de l'une à l'autre.

const Orbite := preload("res://bench/ui/orbite.gd")
const ACCENTS := [Color(1.0, 0.812, 0.62), Color(0.663, 0.847, 1.0), Color(1.0, 0.416, 0.333)]
const VOILES := [Color(0.075, 0.05, 0.03, 0.6), Color(0.012, 0.016, 0.031, 0.62), Color(0.14, 0.012, 0.01, 0.74)]

const SHADER := "
shader_type canvas_item;
uniform vec2 taille = vec2(1000.0, 260.0);
uniform float difficulte = 1.0;
uniform float anime = 1.0;
uniform vec4 teinte : source_color = vec4(0.663, 0.847, 1.0, 1.0);
varying vec2 pos;
void vertex() { pos = VERTEX; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * bruit(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return s;
}
void fragment() {
	vec2 q = pos - taille * 0.5;
	float r = min(taille.y * 0.37, taille.x * 0.2);
	float t = TIME * anime;
	float d = difficulte;
	vec2 b = abs(q) - taille * 0.5 + 22.0;
	float bord = smoothstep(0.6, -0.6, length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 22.0);
	vec3 c = vec3(0.016, 0.024, 0.043);
	vec2 g = floor(pos / 13.0);
	vec2 place = 0.2 + 0.6 * vec2(h2(g + 5.0), h2(g + 9.0));
	c += step(0.955, h2(g)) * smoothstep(0.13, 0.03, distance(fract(pos / 13.0), place)) * (0.45 + 0.45 * sin(t * 1.3 + h2(g + 2.0) * 60.0) * 0.5);
	float l = length(q);
	// Orbite de la lune : derrière la planète en haut, devant en bas.
	vec2 e = vec2(r * 3.9, r * 0.62);
	float k = length(q / e);
	float el = abs(k - 1.0) * k / max(length(q / (e * e)), 0.00001);
	float orbite = smoothstep(1.8, 0.6, el) * 0.34;
	vec3 lune_c = vec3(0.86, 0.88, 0.91);
	float a = t * 0.42 + 0.9;
	vec2 m = vec2(cos(a), sin(a)) * e;
	float rm = r * (0.115 + 0.03 * sin(a));
	float lune = smoothstep(0.7, -0.7, distance(q, m) - rm);
	vec3 lc = lune_c * (0.35 + 0.65 * smoothstep(rm, -rm * 0.5, dot(q - m, vec2(0.8, 0.45))));
	float devant = step(0.0, q.y);
	float mdev = step(0.0, sin(a));
	c = mix(c, vec3(0.75, 0.84, 0.95), orbite * (1.0 - devant));
	c = mix(c, lc, lune * (1.0 - mdev));
	// Lueur autour, plus forte quand l'ombre couvre tout.
	float tot = clamp(d - 1.0, 0.0, 1.0);
	c += teinte.rgb * exp(-max(l - r, 0.0) / (r * mix(0.10, 0.34, tot))) * mix(0.30, 0.62, tot) * (0.94 + 0.06 * sin(t * 1.1) * tot);
	// La planète : mers, terres, nuages, sur une sphère qui tourne.
	if (l < r + 1.0) {
		vec2 u = q / r;
		float z = sqrt(max(0.0, 1.0 - dot(u, u)));
		vec2 s = vec2(atan(u.x, z) + t * 0.06, asin(clamp(u.y, -1.0, 1.0)));
		float n = fbm(s * 2.3 + 3.0);
		float nu = smoothstep(0.52, 0.74, fbm(s * vec2(2.6, 5.0) + vec2(t * 0.02, 9.0)));
		vec3 mer = mix(vec3(0.10, 0.28, 0.48), vec3(0.16, 0.44, 0.66), n);
		vec3 sol = mix(mer, mix(vec3(0.36, 0.44, 0.27), vec3(0.62, 0.53, 0.36), fbm(s * 6.0)), smoothstep(0.50, 0.56, n));
		sol = mix(sol, vec3(0.95, 0.96, 0.98), nu * 0.85);
		sol = mix(sol, sol * teinte.rgb * 1.25, 0.45);
		sol *= 0.42 + 0.72 * clamp(dot(vec3(u, z), normalize(vec3(-0.62, -0.42, 0.66))), 0.0, 1.0);
		sol += teinte.rgb * pow(1.0 - z, 3.0) * 0.55;
		float dx = d < 1.0 ? mix(1.72, 0.80, d) : mix(0.80, 0.0, tot);
		float ombre = smoothstep(r * 0.035, -r * 0.035, distance(q, vec2(dx * r, dx * r * 0.12)) - r * 0.985);
		sol = mix(sol, vec3(0.012, 0.016, 0.028), ombre * 0.985);
		c = mix(c, sol, smoothstep(0.7, -0.7, l - r));
	}
	c = mix(c, teinte.rgb, smoothstep(2.4, 1.0, abs(l - r - 1.5)) * mix(0.55, 1.0, tot));
	c = mix(c, vec3(0.75, 0.84, 0.95), orbite * devant);
	c = mix(c, lc, lune * mdev);
	COLOR = vec4(c, bord * smoothstep(70.0, 110.0, taille.y));   // trop peu de place : rien
}
"


static func matiere() -> ShaderMaterial:
	return Orbite.matiere(SHADER)


static func melange(l: Array, d: float) -> Color:
	var i := clampi(int(d), 0, l.size() - 2)
	return (l[i] as Color).lerp(l[i + 1], clampf(d - i, 0.0, 1.0))

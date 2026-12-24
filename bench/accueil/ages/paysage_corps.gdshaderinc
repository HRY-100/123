// Suite de paysage.gdshaderinc : assemble les planches, l'eau, le ciel et ce qui passe devant.
// Au choix de l'âge : REFLET (fonction reflet(couleur, place), ce qui passe et se reflète) et SOLI
// (force du soleil sur l'eau, avec SOLC sa couleur, SOLX sa place, SOLW sa largeur).

vec3 lire(vec2 q, vec3 W) {
	vec2 u = uvP(q);
	vec3 a = textureLod(tA, u, 0.0).rgb;
	vec3 b = textureLod(tB, u, 0.0).rgb;
	vec3 c = textureLod(tC, u, 0.0).rgb;
	a *= a * KE.x;
	b *= b * KE.y;
	c *= c * KE.z;
	eclairer(a, b, c, W, q);
	return a + b + c;
}

void fragment() {
	vec2 e = (UV * R - C0) / S;
	vec2 q = e;
	float Z = 1.0;
	vec4 D;
	for (int i = 0; i < 2; i++) {
		D = textureLod(tD, uvP(q), 0.0);
		Z = ZN * exp2(D.r * log2(ZF / ZN));
		q = e + CAM * ZN * 0.050 / Z;
	}
	D = textureLod(tD, uvP(q), 0.0);
	q.x += D.b * VENT * (sin(T * 1.9 + q.x * 31.0 + q.y * 17.0) + 0.6 * sin(T * 3.7 + q.x * 83.0)) * 0.0011;
	if (q.y > 0.01) {
		float Zs = HC * F / q.y;
		Z = mix(Z, Zs, smoothstep(0.30, 0.10, abs(Zs / Z - 1.0)));
	}
	float hm = smoothstep(-0.599, -0.590, q.y);
	float a = textureLod(tA, uvP(q), 0.0).a * hm;
	vec3 W = vec3(q.x * Z / F, HC - q.y * Z / F, Z);
	vec3 k;
	float eau = smoothstep(0.45, 0.6, D.g) * step(0.004, q.y);
	if (eau > 0.0) {
		float Zw = min(HC * F / q.y, 30000.0);
		vec2 w = vec2(q.x * Zw / F, Zw);
		float at = 1.0 / (1.0 + Zw * EAUL);
		vec2 m = w * EAUE;
		vec2 s = vec2(fb(m + vec2(T * 0.21, T * 0.33), 4) - fb(m + vec2(0.35, 0.0) + vec2(T * 0.21, T * 0.33), 4),
				fb(m * 1.7 + vec2(-T * 0.27, T * 0.24), 4) - fb(m * 1.7 + vec2(0.0, 0.35) + vec2(-T * 0.27, T * 0.24), 4));
		vec2 r = q + vec2(s.x * 0.55, s.y) * EAUA * (at * 0.75 + 0.25) * (0.25 + min(q.y * 1.6, 1.0));
		if (textureLod(tD, uvP(r), 0.0).g < 0.5) { r = q + vec2(s.x * 0.3, 0.0) * EAUA * 0.2; }
		if (textureLod(tD, uvP(r), 0.0).g < 0.5) { r = q; }
		vec3 ref = lire(r, W) + (1.0 - textureLod(tA, uvP(r), 0.0).a) * ciel(vec2(r.x, -abs(r.y) * 0.92 - 0.004));
#ifdef REFLET
		ref = reflet(ref, r);
#endif
		float cs = clamp(q.y / length(vec3(q, F)) + s.y * 0.22, 0.0, 1.0);
		k = mix(EAUC * (0.8 + 0.6 * s.x), ref, 0.03 + 0.97 * pow(1.0 - cs, 4.0));
#ifdef SOLI
		k += SOLC * pow(max(0.0, 1.0 - abs(q.x - SOLX) / (SOLW * (0.35 + q.y))), 2.0) * smoothstep(0.10, 0.34, s.y * at * 1.6 + s.x * 0.5) * SOLI;
#endif
		k = air(k, 1.0, Zw, vec3(w.x, 0.0, w.y), q);
		a = 1.0;
	} else {
		k = air(lire(q, W) * hm, a, Z, W, q);
		if (a < 0.999) { k += (1.0 - a) * ciel(e); }
	}
	vec2 ox = vec2(1.5 / 1024.0, 0.0);
	vec2 oy = vec2(0.0, 1.5 / 542.0);
	vec2 u = uvP(q);
	float dm = min(min(textureLod(tD, u + ox, 0.0).r, textureLod(tD, u - ox, 0.0).r), min(textureLod(tD, u + oy, 0.0).r, textureLod(tD, u - oy, 0.0).r));
	k = devant(k, e, a < 0.5 ? 1e6 : min(Z, ZN * exp2(dm * log2(ZF / ZN)) * 1.02), eau);
	COLOR = vec4(ton(max(k, vec3(0.0)) * EN * EXPO) + (ign(FRAGCOORD.xy + fract(T) * 57.0) - 0.5) / 255.0, 1.0);
}

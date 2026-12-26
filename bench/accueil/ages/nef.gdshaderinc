// La nef de l'Âge III (maquette « Douze interfaces ») : hasards, marbre veiné et ombre des colonnes,
// communs au mur, à la nef et à la poussière. Une unité = un mètre ; les yeux sont à HE du sol.

const float HE = 4.0;               // hauteur des yeux
const float XC = 3.75;             // rangées de colonnes, à gauche et à droite
const float Z0 = 5.2;              // première colonne
const float DZ = 3.0;               // pas des colonnes

// Ombre des colonnes et de leur entablement au point P, soleil vers S : calcul direct, la rangée est régulière.
float omb(vec3 P, vec3 S) {
	float t = (sign(S.x) * XC - P.x) / S.x;
	if (t <= 0.0) { return 0.0; }
	float z = P.z + S.z * t;
	float y = P.y + S.y * t;
	float e = 0.02 + t * 0.012;
	if (y < -HE) { return 0.0; }
	float d = abs(mod(z - Z0 + DZ * 0.5, DZ) - DZ * 0.5) * abs(S.x) / length(S.xz);
	float r = y > 2.84 ? 0.70 : mix(0.58, 0.46, clamp((y + HE) / 6.6, 0.0, 1.0));
	float fin = Z0 + DZ * 6.0 + 0.9;
	float o = z > fin ? 0.0 : smoothstep(r + e, r - e, d);
	float b = smoothstep(3.2 - e, 3.2 + e, y) * smoothstep(5.1 + e + 0.9 * S.y / abs(S.x), 5.1 - e, y) * step(z, fin);
	return max(o * step(y, 3.2), b);
}

# Contre-épreuve d'I-02-05 : remet un défaut dans la copie (python3 defauts.py <copie> <n>).
import sys
P, n = sys.argv[1], int(sys.argv[2])
D = {
 1: ("bench/demography.gd", "	var held := maxi(0, k - unemp_cap)", "	var held := 0   # DÉFAUT 1 : plafond ignoré"),
 2: ("bench/citizens.gd", "		if _add_household() == 0:\n			break\n		steps += 1\n",
     "		if _add_household() == 0:\n			break\n		steps += 1\n	steps = 0\n	while total() > target + hh.MAX_MEM and steps < 60 and hh.n > 0:   # DÉFAUT 2 : retrait au hasard\n		_leave_one(_hh[_rng.randi() % n_pers])\n		steps += 1\n"),
 3: ("bench/citizens.gd", '"vals": {"n": 1, "personnes": n, "motif": motif}})\n	return n\n\n\n# --- Personnes', '"vals": {"n": 1, "personnes": n}})   # DÉFAUT 3 : départ sans motif\n	return n\n\n\n# --- Personnes'),
 4: ("bench/citizens.gd", "	return mini(n, int(ceil(libres / HH_MEAN_SIZE)))", "	return n   # DÉFAUT 4 : logements libres ignorés"),
 5: ("bench/citizens.gd", "	if day != _arr_day or q != _arr_next:\n		return\n", "	if day != _arr_day:   # DÉFAUT 5 : étapes rejouées ou dans le désordre acceptées\n		return\n"),
}
f, old, new = D[n]
p = P + "/" + f
s = open(p, encoding="utf-8").read()
assert s.count(old) == 1, (n, s.count(old))
open(p, "w", encoding="utf-8").write(s.replace(old, new))
print("défaut", n, "posé dans", f)

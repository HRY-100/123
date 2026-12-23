#!/usr/bin/env python3
"""I-02-02 : écarts jour par jour entre deux séries d'indicateurs (CSV « ; » écrits par
ville8_30j.gd ou comparaison_30j.gd), l'une avec l'ancien code, l'autre avec le nouveau.

Pour chaque indicateur : écart relatif maximal sur les jours, |nouveau − ancien| / |ancien|
(écart absolu pour les taux : chômage, satisfaction). Verdict « ± 1 % » sur les indicateurs
communs aux deux fichiers.

    python3 compare_csv.py <ancien.csv> <nouveau.csv> [seuil]
"""
import csv
import sys

TAUX = ("chomage", "satisfaction")


def lire(p):
    with open(p, encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter=";"))


def main():
    a, b = lire(sys.argv[1]), lire(sys.argv[2])
    seuil = float(sys.argv[3]) if len(sys.argv) > 3 else 0.01
    cles = [k for k in a[0] if k in b[0] and k != "jour"]
    n = min(len(a), len(b))
    hors = []
    for k in cles:
        pire, jour = 0.0, 0
        for j in range(n):
            x, y = float(a[j][k]), float(b[j][k])
            e = abs(y - x) if k in TAUX else (abs(y - x) / abs(x) if x != 0 else abs(y))
            if e > pire:
                pire, jour = e, j + 1
        fin = "%s → %s" % (a[n - 1][k], b[n - 1][k])
        mark = "HORS" if pire > seuil else "ok  "
        if pire > seuil:
            hors.append(k)
        print("%s %-15s écart max %7.3f %s (jour %d) ; dernier jour %s" % (mark, k, 100 * pire, "pts" if k in TAUX else "%", jour, fin))
    print("RÉSULTAT : %d jours, %s" % (n, "tous à ± %.0f %%" % (100 * seuil) if not hors else "hors bornes : " + ", ".join(hors)))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""I-02-01 : le jeu se comporte-t-il exactement comme avant ?

Compare deux états écrits par determinisme_30j.gd (même emplacement 6, même graine, 30 jours),
l'un avec le code d'avant I-02-01 (étiquette avant-I-02-01), l'autre avec le nouveau code.
On retire seulement ce que l'ancien code ne peut pas écrire :
- les nouveaux champs des personnes (birth, sex, status, hurt, unemp, lfail) ;
- l'état du nouveau générateur « personnes » ;
- l'empreinte de « meta », calculée sur le contenu (elle change donc avec ces champs) ;
- la date et l'heure de la sauvegarde (comme compare_determinisme.py).
Tout le reste doit être identique.

    python3 compare_ancien_nouveau.py <ancien.json> <nouveau.json>
"""
import json
import sys

NOUVEAUX = ("birth", "sex", "status", "hurt", "unemp", "lfail")


def nettoie(d):
    d = json.loads(json.dumps(d))
    m = d.get("meta")
    if isinstance(m, dict):
        for k in ("saved_unix", "saved_local", "hash"):
            m.pop(k, None)
    p = d.get("people")
    if isinstance(p, dict):
        for k in NOUVEAUX:
            p.pop(k, None)
    r = d.get("registry")
    if isinstance(r, dict) and isinstance(r.get("rng"), dict):
        r["rng"].pop("personnes", None)
    return d


def ecarts(a, b):
    a, b = nettoie(a), nettoie(b)
    return [k for k in sorted(set(a) | set(b))
            if json.dumps(a.get(k), sort_keys=True) != json.dumps(b.get(k), sort_keys=True)]


def main():
    with open(sys.argv[1], encoding="utf-8") as f:
        A = json.load(f)
    with open(sys.argv[2], encoding="utf-8") as f:
        B = json.load(f)
    for partie in ("depart", "fin"):
        e = ecarts(A[partie], B[partie])
        print("COMPARE %s : %s" % (partie, "identiques" if not e else "différences " + str(e)))
    print("COMPARE argent final : %.2f / %.2f" % (A["fin"]["money"], B["fin"]["money"]))
    pa, pb = A["fin"].get("people", {}), B["fin"].get("people", {})
    print("COMPARE personnes finales : %s / %s ; ménages %s / %s" % (pa.get("n"), pb.get("n"), pa.get("hh_n"), pb.get("hh_n")))
    ok = not ecarts(A["fin"], B["fin"]) and not ecarts(A["depart"], B["depart"])
    print("COMPARE ANCIEN/NOUVEAU : %s" % ("IDENTIQUES" if ok else "DIFFÉRENTS"))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()

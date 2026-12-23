#!/usr/bin/env python3
"""Intervention I-01-07, T-INT-09 : compare deux états écrits par determinisme_30j.gd.

    python3 outils/tests/compare_determinisme.py <dossier user://determinisme> a b

Affiche, pour l'état de départ et l'état final, les clés de premier niveau qui diffèrent et,
pour les bâtiments, le nombre de bâtiments touchés par champ. Code de sortie 0 si les deux
états finaux sont identiques, 1 sinon.
"""
import json
import os
import sys


def sans_date(d):
    """Décision D-1 A du 12 déc. 2026 (I-01-08) : la date et l'heure de la sauvegarde
    (meta.saved_unix, meta.saved_local, format 11) sont ignorées, comme « date » au format 10."""
    d = dict(d)
    if isinstance(d.get("meta"), dict):
        m = dict(d["meta"])
        m.pop("saved_unix", None)
        m.pop("saved_local", None)
        d["meta"] = m
    return d


def ecarts(a, b):
    a, b = sans_date(a), sans_date(b)
    cles = sorted(set(a) | set(b))
    return [k for k in cles if json.dumps(a.get(k), sort_keys=True) != json.dumps(b.get(k), sort_keys=True)]


def detail_batiments(a, b):
    la, lb = a.get("buildings", []), b.get("buildings", [])
    if len(la) != len(lb):
        return {"nombre": "%d / %d" % (len(la), len(lb))}
    out = {}
    for x, y in zip(la, lb):
        for k in set(x) | set(y):
            if json.dumps(x.get(k)) != json.dumps(y.get(k)):
                out[k] = out.get(k, 0) + 1
    return out


def main():
    dossier, ea, eb = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(os.path.join(dossier, ea + ".json"), encoding="utf-8") as f:
        A = json.load(f)
    with open(os.path.join(dossier, eb + ".json"), encoding="utf-8") as f:
        B = json.load(f)
    for partie in ("depart", "fin"):
        e = ecarts(A[partie], B[partie])
        d = detail_batiments(A[partie], B[partie]) if "buildings" in e else {}
        print("COMPARE %s %s/%s : %s %s" % (partie, ea, eb, "identiques" if not e else "différences " + str(e), d or ""))
    print("COMPARE argent final : %.2f / %.2f" % (A["fin"]["money"], B["fin"]["money"]))
    identiques = not ecarts(A["fin"], B["fin"])
    print("COMPARE RÉSULTAT : %s" % ("IDENTIQUES" if identiques else "DIFFÉRENTS"))
    sys.exit(0 if identiques else 1)


if __name__ == "__main__":
    main()

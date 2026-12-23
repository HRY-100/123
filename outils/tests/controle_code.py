#!/usr/bin/env python3
"""Contrôles du code (intervention I-00-03, plan de tests §5).

Recherches dans bench/*.gd, sans lancer le jeu. Chaque règle porte l'intervention qui l'active :
une règle active doit avoir 0 occurrence non autorisée ; une règle inactive est seulement comptée,
pour suivre l'état de départ.

    python3 outils/tests/controle_code.py          # règles actives ; code de sortie 1 si échec
    python3 outils/tests/controle_code.py --tous   # toutes les règles, avec leurs occurrences
"""
import os
import re
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BENCH = os.path.join(RACINE, "bench")

SIMULATION = ["city_life.gd", "citizens.gd", "households.gd", "economy.gd", "dispatch.gd",
              "missions.gd", "weather.gd", "fleet.gd", "city_build.gd", "demography.gd"]

# id : (actif, intervention, description, motif, fichiers visés (None = tous), autorisés)
# « autorisés » : liste de (fichier, fragment de ligne) tolérés.
REGLES = {
    "C-01": (True, "I-01-06", "aucune écriture de _money hors ledger.gd (le chargement passe par ledger.open)",
             r"(?<!\w)_money\s*([-+*/]?=)(?!=)", None,
             [("ledger.gd", "")]),
    "C-02": (True, "I-01-09", "aucune écriture de bad",
             r"\.bad\s*([-+]?=)(?!=)|\"bad\"\s*:", None, []),
    "C-03": (True, "I-01-09", "aucun appel de _degrade",
             r"(?<![\w])_degrade\(", None, []),
    "C-04": (False, "I-07-02", "aucune écriture de _mood hors social.gd et du chargement",
             r"(?<!\w)_mood\s*([-+*/]?=)(?!=)", None,
             [("social.gd", ""), ("game_scene.gd", "_mood = float(data.get")]),
    "C-05": (True, "I-02-02", "aucune écriture de _residents",
             r"(?<!\w)_residents\s*([-+*/]?=)(?!=)", None, []),
    "C-06": (True, "I-01-10", "dispatch ne lit plus l'état interne du trafic",
             r"_v_on|_v_seg", ["dispatch.gd"], []),
    "C-07": (True, "I-01-07", "aucun tirage sur le générateur global dans la simulation",
             r"(?<![\w.])(randi|randf|randf_range|randi_range)\(", SIMULATION, []),
    "C-08": (True, "I-01-01", "aucune borne d'impôt à 25",
             r"clampi\([^\n]*,\s*0\s*,\s*25\s*\)", ["missions.gd"], []),
    "C-09": (True, "I-01-01", "aucun organisme réel nommé dans les textes",
             r"Météo-France|Meteo-France", None, []),
    "C-10": (True, "I-01-03", "mois fixe de 30 jours seulement pour relire les anciennes sauvegardes",
             r"DAYS_PER_MONTH", None,
             [("city_data.gd", "const DAYS_PER_MONTH"), ("city_data.gd", "return DAYS_PER_MONTH"),
              ("city_life.gd", "k * DAYS_PER_MONTH"), ("city_life.gd", "k = day / DAYS_PER_MONTH")]),
    "C-12": (True, "I-01-07", "générateurs de la simulation donnés par le registre (aucune graine fixe ni randomize)",
             r"(?<![\w.])_rng\.seed\s*=|_rng\.randomize\(|\.shuffle\(\)|\.pick_random\(\)", SIMULATION,
             [("city_build.gd", "_rng.seed = bid * 7919 + 17")]),
    "C-11": (True, "I-01-04", "identifiants de bâtiment donnés par le registre seulement",
             r"(?<!\w)_next_id(?!\w)", None, []),
    "C-13": (True, "I-02-01", "tranche d'âge (_age) écrite seulement à la création, à l'échange de retrait et au passage d'âge",
             r"(?<![\w])_age\[[^\]]*\]\s*=(?!=)", None,
             [("citizens.gd", "_age[i] = age"), ("citizens.gd", "_age[i] = _age[last]"), ("citizens.gd", "_age[i] = band_new")]),
    "C-14": (True, "I-02-03, I-02-04", "naissances, décès, blessures graves, formation et séparation des ménages seulement par demography.gd",
             r"(?<![\w])(born|die|after_death|set_hurt|move_person|new_household_for|relocate|demote_household|add_partner|leave_person|leave_failed|clear_leave_fail|set_profile)\(", None,
             [("demography.gd", ""), ("citizens.gd", "func born("), ("citizens.gd", "func die("),
              ("citizens.gd", "func after_death("), ("citizens.gd", "func set_hurt("),
              ("citizens.gd", "func move_person("), ("citizens.gd", "func new_household_for("), ("citizens.gd", "func relocate("),
              ("citizens.gd", "func demote_household("), ("citizens.gd", "func add_partner("), ("citizens.gd", "func leave_person("),
              ("citizens.gd", "func leave_failed("), ("citizens.gd", "func clear_leave_fail("), ("citizens.gd", "func set_profile("),
              ("citizens.gd", "\tmove_person(i, h2)"), ("citizens.gd", "var w := die(i)")]),
}


def sans_commentaire(ligne):
    """Retire un commentaire # qui n'est pas dans une chaîne."""
    dans, q = False, ""
    for i, ch in enumerate(ligne):
        if dans:
            if ch == "\\":
                continue
            if ch == q:
                dans = False
        elif ch in "\"'":
            dans, q = True, ch
        elif ch == "#":
            return ligne[:i]
    return ligne


def occurrences(regle):
    _, _, _, motif, fichiers, autorises = regle
    rx = re.compile(motif)
    noms = fichiers or sorted(f for f in os.listdir(BENCH) if f.endswith(".gd"))
    out = []
    for nom in noms:
        chemin = os.path.join(BENCH, nom)
        if not os.path.exists(chemin):
            continue
        with open(chemin, encoding="utf-8") as f:
            for n, ligne in enumerate(f, 1):
                code = sans_commentaire(ligne)
                # C-09 vise aussi les textes : on garde la ligne entière
                cible = ligne if "Météo" in motif else code
                if not rx.search(cible):
                    continue
                if any(nom == a and frag in ligne for a, frag in autorises):
                    continue
                out.append("%s:%d: %s" % (nom, n, ligne.strip()[:110]))
    return out


def main():
    tous = "--tous" in sys.argv
    echecs = 0
    for rid, regle in REGLES.items():
        actif, inter, desc = regle[0], regle[1], regle[2]
        if not actif and not tous:
            continue
        occ = occurrences(regle)
        etat = ("OK   " if not occ else "ÉCHEC") if actif else "inactif"
        print("%s %-7s %s (%s) : %d occurrence(s)" % (rid, etat, desc, inter, len(occ)))
        if occ and (actif or tous):
            for o in occ[:12]:
                print("      " + o)
            if len(occ) > 12:
                print("      … %d de plus" % (len(occ) - 12))
        if actif and occ:
            echecs += 1
    nb_actifs = sum(1 for r in REGLES.values() if r[0])
    print("CONTRÔLES : %d règle(s) active(s), %d échec(s)" % (nb_actifs, echecs))
    return 1 if echecs else 0


if __name__ == "__main__":
    sys.exit(main())

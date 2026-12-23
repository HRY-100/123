# I-02-04c : contre-épreuve. Remet un défaut dans une copie du projet (argument : 1 à 5).
# 1 : une tranche oubliée par l'horloge (3 tranches abonnées au lieu de 4) (D-40)
# 2 : garde des tranches retirée : une tranche peut être refaite ou faite dans le désordre (D-40)
# 3 : coupures fausses : tout le relevé dans la dernière tranche (D-40)
# 4 : identifiant du nouveau ménage pris sans tenir compte du tiers (D-41)
# 5 : tranches abonnées en priorité 45, après le relevé mais hors de la place de la démographie (D-40)
import sys
copie, n = sys.argv[1], int(sys.argv[2])
def rep(p, old, new):
    p = copie + "/" + p
    s = open(p).read(); assert s.count(old) == 1, (p, old[:60]); open(p, "w").write(s.replace(old, new))
if n == 1:
    rep("bench/city_life.gd", "\tfor q in 4:\n\t\tclock.subscribe(\"day\", 40, \"démographie %d/4\"", "\tfor q in 3:\n\t\tclock.subscribe(\"day\", 40, \"démographie %d/4\"")
if n == 2:
    rep("bench/demography.gd", "\tif day != done_day or q != _part_next:\n", "\tif day != done_day:\n")
if n == 3:
    rep("bench/demography.gd", "\t\tif _cuts.size() < PARTS and acc * PARTS >= tot * _cuts.size():\n\t\t\t_cuts.append(x)\n", "")
if n == 4:
    rep("bench/households.gd", "\t\twhile tier >= 0 and registry and", "\t\twhile false and tier >= 0 and registry and")
if n == 5:
    rep("bench/city_life.gd", "\t\tclock.subscribe(\"day\", 40, \"démographie %d/4\"", "\t\tclock.subscribe(\"day\", 45, \"démographie %d/4\"")
print("défaut %d posé" % n)

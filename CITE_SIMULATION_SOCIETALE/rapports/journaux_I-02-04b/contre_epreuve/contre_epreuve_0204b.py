# I-02-04b : contre-épreuve. Remet un défaut dans une copie du projet (argument : 1 à 4).
# 1 : chargement sans remise à zéro ni statistiques avant les effets (D-33, D-34)
# 2 : horloge non calée au chargement (D-35)
# 3 : restes non remis (D-36 : emplois en attente, compteur d'incidents, heure)
# 4 : vitesse du trafic lue pendant les effets du chargement (D-39)
import sys
copie, n = sys.argv[1], int(sys.argv[2])
def rep(p, old, new):
    p = copie + "/" + p
    s = open(p).read(); assert s.count(old) == 1, (p, old[:60]); open(p, "w").write(s.replace(old, new))
if n == 1:
    rep("bench/game_scene.gd", "\t_sick_avg = 0.0\n\t_unemployment = 0.0\n\t_q_relief.fill(0.0)\n\t_compute_stats()\n", "")
if n == 2:
    rep("bench/game_scene.gd", "\t_clock.cale(_day_index())\n", "")
if n == 3:
    rep("bench/citizens.gd", "\t_day_work_due = false   #", "\tpass   #")
    rep("bench/dispatch.gd", "\t_next = 1   #", "\tpass   #")
    rep("bench/game_scene.gd", "\t_update_hour()\n", "")
if n == 4:
    rep("bench/city_life.gd", "vehicle_count() > 20 and not _fx_loading:", "vehicle_count() > 20:")
print("défaut %d posé" % n)

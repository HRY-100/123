# I-02-05 (audit) : compteurs de sonde dans une copie du projet, jamais dans le projet.
# Usage : python3 instrumenter_copie.py <copie>
import sys
copie = sys.argv[1]
def rep(p, old, new):
    p = copie + "/" + p
    s = open(p).read(); assert s.count(old) == 1, (p, old[:60]); open(p, "w").write(s.replace(old, new))
rep("bench/citizens.gd", "var _count_moves := false", "var sonde := {\"arr_hh\": 0, \"arr_pers\": 0, \"arr_refus\": 0, \"alea_hh\": 0, \"alea_pers\": 0, \"effort_hh\": 0, \"effort_pers\": 0}   # SONDE\nvar _count_moves := false")
rep("bench/citizens.gd", "\tif home < 0:\n\t\treturn 0\n\tif _count_moves:\n\t\t_arrived += 1\n",
    "\tif home < 0:\n\t\tsonde.arr_refus += 1   # SONDE\n\t\treturn 0\n\tsonde.arr_hh += 1   # SONDE\n\tsonde.arr_pers += n   # SONDE\n\tif _count_moves:\n\t\t_arrived += 1\n")
rep("bench/citizens.gd", "\t\t_leave_one(_hh[_rng.randi() % n_pers])\n",
    "\t\tsonde.alea_hh += 1   # SONDE\n\t\tsonde.alea_pers += _leave_one(_hh[_rng.randi() % n_pers])\n")
rep("bench/citizens.gd", "\t\t\tvar n := _leave_one(h)\n\t\t\tgame._settle_demand",
    "\t\t\tvar n := _leave_one(h)\n\t\t\tsonde.effort_hh += 1   # SONDE\n\t\t\tsonde.effort_pers += n   # SONDE\n\t\t\tgame._settle_demand")
print("copie instrumentée")

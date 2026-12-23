#!/bin/bash
# I-02-04 : contre-épreuve. Dans une copie du projet, un défaut à la fois ; test_i0204 doit le voir.
#  1. move_person ne tient plus le compte des logés (_home_n) ;
#  2. leave_failed ne compte plus les échecs de départ du foyer ;
#  3. _join ne vérifie plus la place dans le logement de l'hôte.
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-04/contre_epreuve
for n in 1 2 3; do
  rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/
  python3 - $P $n <<'PY'
import sys
p, n = sys.argv[1], sys.argv[2]
def change(f, a, b):
    s = open(f).read()
    assert s.count(a) == 1, (f, a)
    open(f, "w").write(s.replace(a, b))
if n == "1":
    change(p + "/bench/citizens.gd", "\t\t_home_n[old] = int(_home_n.get(old, 1)) - 1\n\t\t_home_n[dest] = int(_home_n.get(dest, 0)) + 1\n", "")
elif n == "2":
    change(p + "/bench/citizens.gd", "\t_lfail[i] = mini(255, int(_lfail[i]) + 1)\n", "")
else:
    change(p + "/bench/demography.gd", "\tif not _has_room(c, hh.home[h_host], n_guest) and hh.home[h_host] != hh.home[h_guest]:",
        "\tif false and not _has_room(c, hh.home[h_host], n_guest) and hh.home[h_host] != hh.home[h_guest]:")
PY
  (cd $P && diff -r /home/user/CITE/bench $P/bench > $J/defaut_$n.diff; timeout 1500 $G --headless --path . -s res://outils/tests/test_i0204.gd > $J/defaut_$n.log 2>&1)
  echo "défaut $n : $(grep -c 'TEST ÉCHEC' $J/defaut_$n.log) échec(s) ; $(grep 'I-02-04 :' $J/defaut_$n.log)" >> $J/resume.txt
done
rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/

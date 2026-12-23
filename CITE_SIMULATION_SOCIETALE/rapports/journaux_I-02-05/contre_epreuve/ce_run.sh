#!/bin/bash
# Contre-épreuve : un défaut à la fois dans la copie, test_i0205 lancé dans la copie.
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-05/contre_epreuve
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
for n in 1 2 3 4 5; do
  rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/
  python3 $J/defauts.py $P $n > $J/defaut_$n.log
  (cd $P && timeout 900 $G --headless --path . -s res://outils/tests/test_i0205.gd >> $J/defaut_$n.log 2>&1)
  echo "défaut $n : $(grep -c 'TEST ÉCHEC' $J/defaut_$n.log) échecs ; $(grep 'TEST I-02-05' $J/defaut_$n.log) ; $(grep -c 'SCRIPT ERROR' $J/defaut_$n.log) erreurs de script"
done
rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/

#!/bin/bash
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-02/serie/phase3_alterne
cd $P
for k in 1 2 3; do
  for avant in test_phase2 test_phase45; do
    timeout 1500 $G --headless --path . -s res://outils/tests/$avant.gd > $J/chaine_${avant}_$k.log 2>&1
    timeout 1500 $G --headless --path . -s res://outils/tests/diag_phase3.gd > $J/chaine_apres_${avant}_$k.log 2>&1
    echo "après $avant ($k) : $(grep -E 'réussis' $J/chaine_${avant}_$k.log) ; phase 3 : $(grep -E 'ÉCHEC|réussis' $J/chaine_apres_${avant}_$k.log | cut -c1-160 | tr '\n' ' ')" >> $J/resume.txt
    grep "^DIAG" $J/chaine_apres_${avant}_$k.log >> $J/resume.txt
  done
done
echo CHAINE_FINIE >> $J/resume.txt

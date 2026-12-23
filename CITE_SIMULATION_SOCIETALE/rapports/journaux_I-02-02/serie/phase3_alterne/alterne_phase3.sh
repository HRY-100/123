#!/bin/bash
A=/tmp/claude-0/s/701227041736/scratchpad/ancien_0202
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-02/serie
mkdir -p $J/phase3_alterne
for k in 1 2 3 4 5 6; do
  (cd $A && timeout 1500 $G --headless --path . -s res://outils/tests/test_phase3.gd > $J/phase3_alterne/ancien_$k.log 2>&1)
  echo "ancien $k : $(grep -E 'ÉCHEC|réussis' $J/phase3_alterne/ancien_$k.log | cut -c1-160 | tr '\n' ' ')" >> $J/phase3_alterne/resume.txt
  (cd $P && timeout 1500 $G --headless --path . -s res://outils/tests/diag_phase3.gd > $J/phase3_alterne/nouveau_$k.log 2>&1)
  echo "nouveau $k : $(grep -E 'ÉCHEC|réussis' $J/phase3_alterne/nouveau_$k.log | cut -c1-160 | tr '\n' ' ')" >> $J/phase3_alterne/resume.txt
  grep "^DIAG" $J/phase3_alterne/nouveau_$k.log >> $J/phase3_alterne/resume.txt
done
echo ALTERNE_FINI >> $J/phase3_alterne/resume.txt

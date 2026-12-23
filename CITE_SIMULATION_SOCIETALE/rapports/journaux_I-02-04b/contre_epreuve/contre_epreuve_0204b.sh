#!/bin/bash
# I-02-04b : contre-épreuve, un défaut à la fois, dans une copie du projet.
S=/tmp/claude-0/s/701227041736/scratchpad; P=$S/d13/projet; G=$S/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-04b/contre_epreuve
for n in 1 2 3 4; do
  rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/
  python3 $J/contre_epreuve_0204b.py $P $n
  timeout 1600 $G --headless --path $P -s res://outils/tests/test_i0204b.gd > $J/defaut_$n.log 2>&1
  echo "défaut $n (code $?) : $(grep -E 'TEST I-02-04b|SCRIPT ERROR' $J/defaut_$n.log | tr '\n' ' ')" >> $J/resume.txt
done
rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/
echo CONTRE_EPREUVE_FINIE >> $J/resume.txt

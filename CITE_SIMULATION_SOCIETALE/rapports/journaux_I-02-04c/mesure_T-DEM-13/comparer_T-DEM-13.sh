#!/bin/bash
# I-02-04c : T-DEM-13 (test_i0203) dans la copie, code d'avant (avant-I-02-04c) puis code actuel, en alternance.
S=/tmp/claude-0/s/701227041736/scratchpad; P=$S/d13/projet; G=$S/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-04c/mesure_T-DEM-13
: > $J/resume.txt
for passage in 1 2; do
  for v in avant-I-02-04c HEAD; do
    rm -rf $P/bench $P/outils
    (cd /home/user/CITE && git archive $v bench outils | tar -x -C $P)
    timeout 1500 $G --headless --path $P -s res://outils/tests/test_i0203.gd > $J/test_i0203_${v}_$passage.log 2>&1
    echo "$v passage $passage : $(grep -E 'MESURE T-DEM-13|TEST I-02-03' $J/test_i0203_${v}_$passage.log | tr '\n' ' ')" >> $J/resume.txt
  done
done
rm -rf $P/bench $P/outils && cp -a /home/user/CITE/bench /home/user/CITE/outils $P/
echo MESURE_FINIE >> $J/resume.txt

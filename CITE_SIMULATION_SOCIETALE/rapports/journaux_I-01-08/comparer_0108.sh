#!/bin/bash
# I-01-08 : ancien code (avant-I-01-08) et nouveau code sur la même sauvegarde de format 10.
cd /home/user/CITE
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
U=/root/.local/share/godot/app_userdata/CITE
J=CITE_SIMULATION_SOCIETALE/rapports/journaux_I-01-08
W=/tmp/claude-0/s/701227041736/scratchpad/wt_avant0108
poser() { rm -f $U/ville_6.json $U/ville_6.json.bak $U/ville_6.v10*.json; cp outils/tests/sauvegardes_v10/ville_6.json $U/ville_6.json; }
rm -rf $W; git worktree add -q $W avant-I-01-08 && cp -r .godot $W/
for s in journal_30j budget_62j; do
  poser; (cd $W && timeout 900 $G --headless --path . -s res://outils/tests/$s.gd -- --etiquette i0108_ancien) > $J/${s}_ancien.log 2>&1
  poser; timeout 900 $G --headless --path . -s res://outils/tests/$s.gd -- --etiquette i0108_nouveau_v10 > $J/${s}_nouveau_v10.log 2>&1
done
git worktree remove --force $W
echo COMPARAISON_FINIE

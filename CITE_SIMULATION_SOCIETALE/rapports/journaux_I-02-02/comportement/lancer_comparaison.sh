#!/bin/bash
# I-02-02 : ville_8 sur 30 jours, ancien code (avant-I-02-02) puis nouveau, deux passages chacun,
# un à la fois. Comparaison à ± 1 % (feuille de route 09 §5, parade au risque).
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
A=/tmp/claude-0/s/701227041736/scratchpad/ancien_0202
N=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
C=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-02/comportement
U=/root/.local/share/godot/app_userdata/CITE/comparaison
cp $C/ville8_30j.gd $A/outils/tests/ville8_30j.gd
cp $C/ville8_30j.gd $N/outils/tests/ville8_30j.gd
for e in a b; do
  (cd $A && timeout 1500 $G --headless --path . -s res://outils/tests/ville8_30j.gd -- --etiquette ancien_$e > $C/ancien_$e.log 2>&1); echo "ancien_$e code $?" >> $C/resume.txt
  (cd $N && timeout 1500 $G --headless --path . -s res://outils/tests/ville8_30j.gd -- --etiquette nouveau_$e > $C/nouveau_$e.log 2>&1); echo "nouveau_$e code $?" >> $C/resume.txt
done
cp $U/ancien_a.csv $U/ancien_b.csv $U/nouveau_a.csv $U/nouveau_b.csv $C/ 2>/dev/null
python3 $C/compare_csv.py $C/ancien_a.csv $C/ancien_b.csv > $C/ancien_a_vs_ancien_b.txt 2>&1
python3 $C/compare_csv.py $C/nouveau_a.csv $C/nouveau_b.csv > $C/nouveau_a_vs_nouveau_b.txt 2>&1
python3 $C/compare_csv.py $C/ancien_a.csv $C/nouveau_a.csv > $C/ancien_vs_nouveau.txt 2>&1
python3 $C/compare_csv.py $C/ancien_b.csv $C/nouveau_b.csv > $C/ancien_vs_nouveau_b.txt 2>&1
echo COMPARAISON_FINIE >> $C/resume.txt

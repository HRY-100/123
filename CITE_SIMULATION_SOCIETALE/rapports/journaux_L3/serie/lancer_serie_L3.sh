#!/bin/bash
# L3 : série complète de fin de lot, un test à la fois.
# Partie 1 : dans le projet, tests existants inchangés (sauf test_i0102, adapté avec D-51 A).
# Partie 2 : déterminisme, fenêtre, saisie, contrôle du code.
P=${PROJET:-/home/user/CITE}
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=${JOURNAUX:-/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_L3/serie}
LISTE=${LISTE:-"test_i0301 test_i0302 test_i0303 test_i0304 test_i0305 test_socle test_i0101 test_i0102 test_i0103 test_i0104 test_i0107 test_i0105 test_i0106 test_i0108 test_i0109 test_i0110 test_i0111 test_i0201 test_i0202 test_i0203 test_i0204 test_i0204b test_i0204c test_i0205 test_etat test_run test_compat test_menages test_phase2 test_phase3 test_phase3b test_phase45 test_audit"}
cd $P
if [ "$1" = "1" ]; then
  echo "--- partie 1 ($P) ---" >> $J/resume.txt
  for t in $LISTE; do
    timeout 1500 $G --headless --path . -s res://outils/tests/$t.gd > $J/$t.log 2>&1
    echo "$t (code $?) : $(grep -E 'TEST .*réussis|FIN|ÉCHEC|SCRIPT ERROR|RÉUSSI|AUDIT _end|AUDIT démo' $J/$t.log | tail -4 | tr '\n' ' ')" >> $J/resume.txt
  done
  echo PARTIE_1_FINIE >> $J/resume.txt
fi
if [ "$1" = "2" ]; then
  D=/root/.local/share/godot/app_userdata/CITE/determinisme
  for e in a b; do
    timeout 900 $G --headless --path . -s res://outils/tests/determinisme_30j.gd -- --etiquette l3_$e --images 0 > $J/determinisme_$e.log 2>&1
  done
  python3 outils/tests/compare_determinisme.py $D l3_a l3_b > $J/determinisme_compare.log; echo "T-INT-09 sans image (code $?) : $(tail -1 $J/determinisme_compare.log)" >> $J/resume.txt
  timeout 2800 $G --headless --path . -s res://outils/tests/test_i0111_fenetre.gd -- --vitesse 40 > $J/test_i0111_fenetre_sans_affichage.log 2>&1
  echo "test_i0111_fenetre sans affichage (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR' $J/test_i0111_fenetre_sans_affichage.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  timeout 1500 xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . -s res://outils/tests/test_i0111_fenetre.gd > $J/test_i0111_fenetre.log 2>&1
  echo "test_i0111_fenetre (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR|signal' $J/test_i0111_fenetre.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  timeout 900 xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . -s res://outils/tests/test_input.gd > $J/test_input.log 2>&1
  echo "test_input (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR|signal' $J/test_input.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  python3 /home/user/CITE/outils/tests/controle_code.py > $J/controle_code.log 2>&1; echo "controle_code (projet) (code $?) : $(tail -1 $J/controle_code.log)" >> $J/resume.txt
  grep -l "SCRIPT ERROR" $J/*.log >> $J/resume.txt
  echo PARTIE_2_FINIE >> $J/resume.txt
fi

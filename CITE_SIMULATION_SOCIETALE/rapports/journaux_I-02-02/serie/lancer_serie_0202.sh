#!/bin/bash
# I-02-02 : série complète, un test à la fois, dans une copie du projet (code du jeu identique)
# dont les tests portent les retouches proposées en D-13 (en attente du propriétaire).
# Partie 1 : tests sans affichage. Partie 2 : déterminisme, fenêtre, saisie, contrôle du code.
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-02/serie
cd $P
if [ "$1" = "1" ]; then
  : > $J/resume.txt
  for t in test_socle test_i0101 test_i0102 test_i0103 test_i0104 test_i0107 test_i0105 test_i0106 test_i0108 test_i0109 test_i0110 test_i0111 test_i0201 test_i0202 test_etat test_run test_compat test_menages test_phase2 test_phase3 test_phase3b test_phase45 test_audit; do
    timeout 1500 $G --headless --path . -s res://outils/tests/$t.gd > $J/$t.log 2>&1
    echo "$t (code $?) : $(grep -E 'TEST .*réussis|FIN|ÉCHEC|SCRIPT ERROR' $J/$t.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  done
  echo PARTIE_1_FINIE >> $J/resume.txt
fi
if [ "$1" = "1b" ]; then
  # Relance, après le correctif 8a02c92 (sauvegarde sans effet sur _pop), des tests passés
  # avant lui pendant la partie 1.
  echo "--- relance après le correctif 8a02c92 ---" >> $J/resume.txt
  for t in test_socle test_i0101 test_i0102 test_i0103 test_i0104 test_i0107 test_i0105 test_i0106 test_i0108 test_i0109 test_i0110 test_i0111 test_i0201 test_i0202 test_etat; do
    timeout 1500 $G --headless --path . -s res://outils/tests/$t.gd > $J/$t.log 2>&1
    echo "$t (code $?) : $(grep -E 'TEST .*réussis|FIN|ÉCHEC|SCRIPT ERROR' $J/$t.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  done
  echo PARTIE_1B_FINIE >> $J/resume.txt
fi
if [ "$1" = "1c" ]; then
  # Relance après le second correctif (chargement : effets calculés avec la population de la
  # ville chargée) : tous les tests sans affichage.
  echo "--- relance après le correctif du chargement ---" >> $J/resume.txt
  for t in test_socle test_i0101 test_i0102 test_i0103 test_i0104 test_i0107 test_i0105 test_i0106 test_i0108 test_i0109 test_i0110 test_i0111 test_i0201 test_i0202 test_etat test_run test_compat test_menages test_phase2 test_phase3 test_phase3b test_phase45 test_audit; do
    timeout 1500 $G --headless --path . -s res://outils/tests/$t.gd > $J/$t.log 2>&1
    echo "$t (code $?) : $(grep -E 'TEST .*réussis|FIN|ÉCHEC|SCRIPT ERROR|RÉUSSI|AUDIT _end' $J/$t.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  done
  echo PARTIE_1C_FINIE >> $J/resume.txt
fi
if [ "$1" = "2" ]; then
  D=/root/.local/share/godot/app_userdata/CITE/determinisme
  for e in a b; do
    timeout 900 $G --headless --path . -s res://outils/tests/determinisme_30j.gd -- --etiquette i0202_$e --images 0 > $J/determinisme_$e.log 2>&1
  done
  python3 outils/tests/compare_determinisme.py $D i0202_a i0202_b > $J/determinisme_compare.log; echo "T-INT-09 sans image (code $?) : $(tail -1 $J/determinisme_compare.log)" >> $J/resume.txt
  timeout 2800 $G --headless --path . -s res://outils/tests/test_i0111_fenetre.gd > $J/test_i0111_fenetre_sans_affichage.log 2>&1
  echo "test_i0111_fenetre sans affichage (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR' $J/test_i0111_fenetre_sans_affichage.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  timeout 1500 xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . -s res://outils/tests/test_i0111_fenetre.gd > $J/test_i0111_fenetre.log 2>&1
  echo "test_i0111_fenetre (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR|signal' $J/test_i0111_fenetre.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  timeout 900 xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . -s res://outils/tests/test_input.gd > $J/test_input.log 2>&1
  echo "test_input (code $?) : $(grep -E 'réussis|ÉCHEC|SCRIPT ERROR|signal' $J/test_input.log | tail -3 | tr '\n' ' ')" >> $J/resume.txt
  python3 /home/user/CITE/outils/tests/controle_code.py > $J/controle_code.log 2>&1; echo "controle_code (projet) (code $?) : $(tail -1 $J/controle_code.log)" >> $J/resume.txt
  grep -l "SCRIPT ERROR" $J/*.log >> $J/resume.txt
  echo PARTIE_2_FINIE >> $J/resume.txt
fi

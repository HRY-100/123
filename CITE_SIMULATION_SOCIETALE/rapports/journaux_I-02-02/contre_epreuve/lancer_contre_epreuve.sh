#!/bin/bash
# I-02-02 : contre-épreuve, 3 défauts volontaires dans la copie de travail, un à la fois ;
# chaque fichier est remis depuis le projet et vérifié identique.
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
R=/home/user/CITE
C=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-02/contre_epreuve
cd $P
: > $C/resume.txt
# (a) personne sans agent ajoutée sans être comptée dans grp_total
sed -i '633s/^\tgrp_total += w$/\tpass   # contre-épreuve (a)/' bench/citizens.gd
diff $R/bench/citizens.gd bench/citizens.gd > $C/a_defaut.diff
timeout 1500 $G --headless --path . -s res://outils/tests/test_i0202.gd > $C/a_test_i0202.log 2>&1
echo "(a) grp_total non compté (code $?) : $(grep -E 'réussis' $C/a_test_i0202.log)" >> $C/resume.txt
grep "ÉCHEC" $C/a_test_i0202.log >> $C/resume.txt
cp $R/bench/citizens.gd bench/citizens.gd; cmp $R/bench/citizens.gd bench/citizens.gd && echo "(a) citizens.gd remis, identique" >> $C/resume.txt
# (b) étape 5 de la migration sautée
sed -i '70s/^\t\t_menages_ponderes(/\t\tif false: _menages_ponderes(/' bench/save_migrations.gd
diff $R/bench/save_migrations.gd bench/save_migrations.gd > $C/b_defaut.diff
timeout 1500 $G --headless --path . -s res://outils/tests/test_i0202.gd > $C/b_test_i0202.log 2>&1
echo "(b) étape 5 sautée (code $?) : $(grep -E 'réussis' $C/b_test_i0202.log)" >> $C/resume.txt
grep "ÉCHEC" $C/b_test_i0202.log >> $C/resume.txt
cp $R/bench/save_migrations.gd bench/save_migrations.gd; cmp $R/bench/save_migrations.gd bench/save_migrations.gd && echo "(b) save_migrations.gd remis, identique" >> $C/resume.txt
# (c) écriture de _residents réintroduite
cp bench/city_life.gd /tmp/claude-0/s/701227041736/scratchpad/city_life_ce.gd
sed -i 's/^\t_settle_demand = clampf(_settle_demand + inflow - outflow, 0.0, float(_housing))$/&\n\tvar _residents := _settle_demand\n\t_residents = _settle_demand   # contre-épreuve (c)/' bench/city_life.gd
diff $R/bench/city_life.gd bench/city_life.gd > $C/c_defaut.diff
python3 outils/tests/controle_code.py > $C/c_controle_code.log 2>&1
echo "(c) écriture de _residents (code $?) : $(grep -E '^C-05|CONTRÔLES' $C/c_controle_code.log | tr '\n' ' ')" >> $C/resume.txt
cp $R/bench/city_life.gd bench/city_life.gd; cmp $R/bench/city_life.gd bench/city_life.gd && echo "(c) city_life.gd remis, identique" >> $C/resume.txt
diff -rq $R/bench bench | grep -v "\.uid" >> $C/resume.txt
echo CONTRE_EPREUVE_FINIE >> $C/resume.txt

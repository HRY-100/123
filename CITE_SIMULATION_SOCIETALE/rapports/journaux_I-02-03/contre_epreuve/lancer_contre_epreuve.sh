#!/bin/bash
# I-02-03 : contre-épreuve. Trois défauts volontaires, un à la fois, dans une copie du projet
# (jamais dans le projet) ; test_i0203 doit échouer à l'endroit attendu.
#   a) D-14 retiré : une naissance n'ajoute plus rien à la demande, un décès n'en retire plus rien
#   b) table de mortalité faussée : GOMPERTZ_B 0,09 → 0,11
#   c) la petite enfance va à l'école (test de statut retiré dans _step_agent)
P=/tmp/claude-0/s/701227041736/scratchpad/d13/projet
G=/tmp/claude-0/s/701227041736/scratchpad/godot/godot
J=/home/user/CITE/CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-03/contre_epreuve
SRC=/home/user/CITE
[ -z "$DEFAUTS" ] && : > $J/resume.txt
for defaut in ${DEFAUTS:-a b c}; do
  rm -rf $P/bench && cp -a $SRC/bench $P/bench && cp -a $SRC/outils/tests/test_i0203.gd $P/outils/tests/
  case $defaut in
    a) python3 - $P/bench/demography.gd <<'PY'
import sys; p=sys.argv[1]; s=open(p).read()
o1='\tgame._settle_demand = maxf(0.0, float(game._settle_demand) - float(n))   # D-14 A'
o2='\tgame._settle_demand = maxf(dem, minf(dem + float(k), float(game._housing)))'
assert s.count(o1)==1 and s.count(o2)==1
s=s.replace(o1,'\tpass   # DÉFAUT a').replace(o2,'\tpass   # DÉFAUT a')
open(p,'w').write(s)
PY
    ;;
    b) sed -i 's/^const GOMPERTZ_B := 0.09$/const GOMPERTZ_B := 0.11   # DÉFAUT b/' $P/bench/demography.gd; grep -c "DÉFAUT b" $P/bench/demography.gd ;;
    c) sed -i 's/var works := (age == 1 and _job\[i\] == 1) or (age == 0 and _status\[i\] != ST_PETITE)/var works := (age == 1 and _job[i] == 1) or age == 0   # DÉFAUT c/' $P/bench/citizens.gd; grep -c "DÉFAUT c" $P/bench/citizens.gd ;;
  esac
  (cd $P && timeout 1800 $G --headless --path . -s res://outils/tests/test_i0203.gd > $J/defaut_$defaut.log 2>&1)
  echo "défaut $defaut : $(grep -E 'ÉCHEC|réussis|SCRIPT ERROR' $J/defaut_$defaut.log | tr '\n' ' ')" >> $J/resume.txt
done
rm -rf $P/bench && cp -a $SRC/bench $P/bench
echo CONTRE_EPREUVE_FINIE >> $J/resume.txt

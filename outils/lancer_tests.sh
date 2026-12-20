#!/usr/bin/env bash
# Lance les tests un par un (Linux). Usage : outils/lancer_tests.sh [chemin_godot]
set -u
cd "$(dirname "$0")/.."
G="${1:-godot}"
"$G" --headless --path . --import >/dev/null 2>&1
code=0
for t in test_referentiel test_controle test_monde test_vue_monde; do
  echo "== $t"
  "$G" --headless --path . -s "res://outils/tests/$t.gd" 2>&1 | grep -E "TEST |RÉSUMÉ|SCRIPT ERROR"
  [ "${PIPESTATUS[0]}" -eq 0 ] || code=1
done
exit $code

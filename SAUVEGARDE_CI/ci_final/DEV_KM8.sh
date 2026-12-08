#!/bin/bash
# Lot KM8, campagne complète unique : arbre figé de Koach 1.0.10 (kalis_adapt 1.0.9 ; kalis_plan 0.4.3, kalis_bench
# 0.5.9 inchangés), C17.57.
#  PART 1-34    : campagne Dart du couple kalis_plan 0.4.3 × Koach 1.0.10, groupe g = (PART+1)/2 (graines
#                 6(g-1)..6g-1 ; 17 : 96-99), part h sur 2 ; témoin lu ; déterminisme vérifié sur le groupe 0-5
#  PART 41-46   : critère 7 bis, six jeux d'adversaires rejoués par Koach 1.0.10 (Dart), témoin relu
#  PART 61-64   : tests (61 : Python, format, analyse ; 62 : kalis_adapt ; 63 : kalis_bench ; 64 : kalis_plan)
#  PART 101-150 : campagne Python de la référence 1.0.10, parts 1/50..50/50, accélérateur C du banc ; un recul de
#                 l'horloge du journal fait planter la saison (DEV_km8_reculs.py : 0 saison plantée = la garde du
#                 temps ne joue jamais sur le banc)
#  PART 151-158 : variante « garde l'écrit une fois sur deux », bilan versé (graines 0-5, parts 1/8..8/8) : plan
#                 identique au plan sans forme (garantie de KM7)
root=$PWD
out=$root/out-packages
status=0
A=$root/packages/kalis_adapt
B=$root/packages/kalis_bench
R=$A/reference
mkdir -p $out
if [ "$PART" -lt 100 ]; then
  for name in kalis_plan kalis_adapt kalis_bench; do
    (cd packages/$name && dart pub get) > $out/$name-pub-$PART.log 2>&1 || { echo "pub get $name échec"; tail -30 $out/$name-pub-$PART.log; status=1; }
  done
fi
if [ "$PART" -ge 61 ]; then
  compiler() {
    if command -v python3-config > /dev/null 2>&1; then
      inc=$(python3-config --includes); suf=$(python3-config --extension-suffix)
    else
      inc="-I$(python3 -c "import sysconfig; print(sysconfig.get_paths()['include'])")"
      suf=$(python3 -c "import sysconfig; print(sysconfig.get_config_var('EXT_SUFFIX'))")
    fi
    if ! echo '#include <Python.h>' | gcc $inc -E - > /dev/null 2>&1; then
      sudo apt-get install -y python3-dev > /dev/null 2>&1
    fi
    gcc -O2 -fno-fast-math -ffp-contract=off -fPIC -shared $inc $R/banc/_kt_num.c -o $R/banc/_kt_num$suf -lm
  }
  compiler > $out/compilation_$PART.log 2>&1 || { echo "compilation de l'accélérateur : échec (Python pur)"; tail -5 $out/compilation_$PART.log; }
  export KT_BANC_C=1 PYTHONHASHSEED=0
fi
if [ "$PART" -ge 1 ] && [ "$PART" -le 34 ]; then
  g=$(( (PART + 1) / 2 )); h=$(( 2 - PART % 2 ))
  a=$(( 6 * (g - 1) )); b=$(( a + 5 )); [ $b -gt 99 ] && b=99
  cd $B
  mkdir -p $out/parts
  extra=""; [ "$g" != 1 ] && extra="--sans-determinisme"
  start=$(date +%s)
  dart run bin/km2.dart --graines $a-$b --coeurs 4 $extra --temoin $R/donnees/temoin --partie $h/2 --sortie $out/parts/km8_g${a}_${b}_partie_${h}_sur_2.json.gz > $out/campagne_${a}_${b}_$h.log 2>&1 || { echo "campagne $a-$b part $h : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  tail -4 $out/campagne_${a}_${b}_$h.log
elif [ "$PART" -ge 41 ] && [ "$PART" -le 46 ]; then
  case $PART in
    41) jeu=km1_v1; adv=$R/donnees/adversaires_v1.json; tem=$R/donnees/adversaires_temoin.json.gz;;
    42) jeu=km1c2; adv=$R/donnees/adversaires_km1c2.json; tem=$R/donnees/adversaires_km1c2_temoin.json.gz;;
    43) jeu=km1c3; adv=$R/donnees/adversaires_km1c3.json; tem=$R/donnees/adversaires_km1c3_temoin.json.gz;;
    44) jeu=km2_b300; adv=$B/docs/data/km2/adversaires_km2_b300.json; tem=$R/donnees/temoin_adversaires/adversaires_km2_b300_temoin.json.gz;;
    45) jeu=km2_complet_b600; adv=$B/docs/data/km2/adversaires_km2_complet_b600.json; tem=$R/donnees/temoin_adversaires/adversaires_km2_complet_b600_temoin.json.gz;;
    46) jeu=km2_b3000; adv=$B/docs/data/km2/adversaires_km2_b3000.json; tem=$R/donnees/temoin_adversaires/adversaires_km2_b3000_temoin.json.gz;;
  esac
  cd $B
  mkdir -p $out/adversaires
  start=$(date +%s)
  dart run bin/km2.dart adversaires --rejouer $adv --temoin-lu $tem --coeurs 4 --sortie $out/adversaires/comparaison_adversaires_km8_$jeu.json > $out/adversaires_$jeu.log 2>&1 || { echo "adversaires $jeu : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  tail -6 $out/adversaires_$jeu.log
elif [ "$PART" = 61 ]; then
  (cd $R && python3 -m pytest tests -q -p no:cacheprovider) > $out/pytest.log 2>&1 || { echo "pytest : échec"; status=1; }
  tail -15 $out/pytest.log
  (cd $R && python3 fixtures/generer_km8.py --verifier) || { echo "fixture km8 : pas à jour"; status=1; }
  for name in kalis_plan kalis_adapt kalis_bench; do
    (cd packages/$name && dart format --output=none --set-exit-if-changed .) > $out/format-$name.log 2>&1 || { echo "format $name : échec"; (cd packages/$name && dart format . >/dev/null; git diff --relative) > $out/format-$name.patch; status=1; }
    (cd packages/$name && git checkout -q -- . ) 2>/dev/null
    (cd packages/$name && dart analyze --fatal-infos) > $out/analyze-$name.log 2>&1 || { echo "analyse $name : échec"; tail -60 $out/analyze-$name.log; status=1; }
  done
elif [ "$PART" = 62 ]; then
  (cd $A && dart test --reporter expanded) > $out/kalis_adapt-test.log 2>&1 || { echo "tests kalis_adapt : échec"; status=1; }
  grep -E "\[E\]|Some tests failed|All tests passed|Expected|Actual" $out/kalis_adapt-test.log | tail -60
elif [ "$PART" = 63 ]; then
  (cd $B && dart test --reporter expanded) > $out/kalis_bench-test.log 2>&1 || { echo "tests kalis_bench : échec"; status=1; }
  grep -E "\[E\]|Some tests failed|All tests passed|Expected|Actual" $out/kalis_bench-test.log | tail -60
elif [ "$PART" = 64 ]; then
  (cd packages/kalis_plan && dart test --reporter expanded) > $out/kalis_plan-test.log 2>&1 || { echo "tests kalis_plan : échec"; status=1; }
  grep -E "\[E\]|Some tests failed|All tests passed|Expected|Actual" $out/kalis_plan-test.log | tail -60
elif [ "$PART" -ge 101 ] && [ "$PART" -le 150 ]; then
  i=$((PART-100))
  cd $R
  start=$(date +%s)
  python3 $root/DEV_km8_reculs.py --graines 100 --coeurs 4 --partie $i/50 --travail $out/py_travail > $out/py_campagne_c${i}_sur_50.log 2>&1 || { echo "campagne python $i/50 : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  head -1 $out/py_campagne_c${i}_sur_50.log
  tail -3 $out/py_campagne_c${i}_sur_50.log
elif [ "$PART" -ge 151 ] && [ "$PART" -le 158 ]; then
  i=$((PART-150))
  cd $R
  start=$(date +%s)
  python3 -m banc.campagne --graines 6 --coeurs 4 --bilan-garde verse --partie $i/8 --travail $out/py_verse > $out/py_verse_c${i}_sur_8.log 2>&1 || { echo "variante verse $i/8 : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  head -1 $out/py_verse_c${i}_sur_8.log
  tail -3 $out/py_verse_c${i}_sur_8.log
fi
exit $status

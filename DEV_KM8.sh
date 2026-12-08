#!/bin/bash
# Lot KM8, run de régénération : fixtures de parité de Koach 1.0.10 produites par la référence Python sur la CI
# (ubuntu-24.04, Python 3.11 : même libm que les tests de la CI), puis tests des fixtures et parité Dart.
#  PART 71 : generer.py, generer_km7.py, generer_km8.py, km2c2/generer_km2c2.py, generer_banc_km2.py ; fichiers
#            copiés dans out-packages/fixtures/ (chemins du dépôt) ; pytest test_fixtures et test_km8 ; dart test
#            de la parité (kalis_adapt) et des fixtures du banc (kalis_bench)
root=$PWD
out=$root/out-packages
status=0
A=$root/packages/kalis_adapt
B=$root/packages/kalis_bench
R=$A/reference
mkdir -p $out
for name in kalis_plan kalis_adapt kalis_bench; do
  (cd packages/$name && dart pub get) > $out/$name-pub.log 2>&1 || { echo "pub get $name échec"; status=1; }
done
cd $R
python3 fixtures/generer.py > $out/generer.log 2>&1 || { echo "generer.py : échec"; status=1; }
python3 fixtures/generer_km7.py >> $out/generer.log 2>&1 || { echo "generer_km7.py : échec"; status=1; }
python3 fixtures/generer_km8.py >> $out/generer.log 2>&1 || { echo "generer_km8.py : échec"; status=1; }
python3 ../test/fixtures/km2c2/generer_km2c2.py >> $out/generer.log 2>&1 || { echo "generer_km2c2.py : échec"; status=1; }
python3 fixtures/generer_banc_km2.py >> $out/generer.log 2>&1 || { echo "generer_banc_km2.py : échec"; status=1; }
cd $root
git status --short packages | tee $out/fixtures_changees.txt
for f in $(git status --short packages | awk '{print $2}'); do
  mkdir -p $out/fixtures/$(dirname $f); cp $f $out/fixtures/$f
done
(cd $R && python3 -m pytest tests/test_fixtures.py tests/test_km8.py -q -p no:cacheprovider) > $out/pytest_fixtures.log 2>&1 || { echo "pytest fixtures : échec"; status=1; }
tail -5 $out/pytest_fixtures.log
(cd $A && dart test test/koach_parite_test.dart test/koach_km7_test.dart test/koach_km8_test.dart --reporter expanded) > $out/dart_parite.log 2>&1 || { echo "parité Dart : échec"; status=1; }
grep -E "\[E\]|Some tests failed|All tests passed" $out/dart_parite.log | tail -10
(cd $B && dart test --reporter expanded) > $out/kalis_bench-test.log 2>&1 || { echo "tests kalis_bench : échec"; status=1; }
grep -E "\[E\]|Some tests failed|All tests passed" $out/kalis_bench-test.log | tail -10
exit $status

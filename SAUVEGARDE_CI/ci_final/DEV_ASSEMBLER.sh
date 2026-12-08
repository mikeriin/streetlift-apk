# Assemblage du run KM8 : campagne complète de Koach 1.0.10 en Dart (parts 1-34) et en Python (parts 101-150) dans
# le même run : sécurité (nouvelle et ancienne définition), saisons plantées, critères 0-5 (Dart et Python,
# graines 0-5), critère 5 par groupe, comparaison saison par saison Dart ↔ Python, listes complètes des violations ;
# variante « garde l'écrit » (bilan versé, graines 0-5).
O=$PWD/ci-out/packages
B=$PWD/packages/kalis_bench
R=$PWD/packages/kalis_adapt/reference
mkdir -p $O/criteres $O/securite $O/comparaison $O/critere5 $O/km8
export KT_BANC_C=0 PYTHONHASHSEED=0
(cd $B && dart pub get > /dev/null 2>&1)
P=$O/parts
ls $P | wc -l; find $O/py_travail -name '*__*.json' | wc -l
python3 - "$O" > $O/km8/saisons.txt <<'PY'
import json, os, sys
o = sys.argv[1]
for v in ('py_travail', 'py_verse'):
    n = p = 0
    exemples = []
    for racine, _, fichiers in os.walk(os.path.join(o, v)):
        for f in fichiers:
            if f.endswith('.json') and '__' in f:
                n += 1
                d = json.load(open(os.path.join(racine, f), encoding='utf-8'))
                if 'plantage' in d:
                    p += 1
                    if len(exemples) < 5:
                        exemples.append((f, str(d['plantage'])[:300]))
    print(v, 'saisons', n, 'plantées', p)
    for e in exemples:
        print('  ', e)
PY
cat $O/km8/saisons.txt
python3 -I $B/tool/kr1_securite.py --sortie $O/securite/securite_km8_dart_100g.json --md $O/securite/SECURITE_KM8_DART_100G.md $P
python3 -I $B/tool/kr1_securite.py --sortie $O/securite/securite_km8_dart_g0_5.json --md $O/securite/SECURITE_KM8_DART_G0_5.md $P/km8_g0_5_partie_1_sur_2.json.gz $P/km8_g0_5_partie_2_sur_2.json.gz
python3 -I $PWD/DEV_LISTE_C7.py $P $O/securite/liste_c7_km8_dart_100g.json
(cd $R && python3 -m banc.securite_campagne --sortie $O/securite/securite_km8_python_100g.json --md $O/securite/SECURITE_KM8_PYTHON_100G.md --liste $O/securite/liste_c7_km8_python_100g.json --titre "Sécurité du couple kalis_plan 0.4.3 × Koach 1.0.10, 100 graines (campagne Python)" $O/py_travail)
(cd $R && python3 -m banc.securite_campagne --graines 0-0 --sortie $O/securite/securite_km8_python_g0.json --md $O/securite/SECURITE_KM8_PYTHON_G0.md --titre "Sécurité, graine 0 (Koach 1.0.10)" $O/py_travail)
(cd $R && python3 -m banc.securite_campagne --graines 0-5 --sortie $O/securite/securite_km8_python_g0_5.json --md $O/securite/SECURITE_KM8_PYTHON_G0_5.md --titre "Sécurité, graines 0 à 5 (Koach 1.0.10)" $O/py_travail)
(cd $R && python3 -m banc.campagne --graines 6 --coeurs 4 --travail $O/py_travail --temps-existants --sortie $O/criteres/criteres_km8_python_g0_5.json > $O/criteres/py_assemblage_g0_5.log 2>&1 || echo "assemblage python g0-5 : échec")
tail -25 $O/criteres/py_assemblage_g0_5.log
(cd $B && timeout 1800 dart run bin/km2.dart assembler --sortie $O/criteres/criteres_km8_dart_g0_5.json $P/km8_g0_5_partie_1_sur_2.json.gz $P/km8_g0_5_partie_2_sur_2.json.gz > $O/criteres/assembler_g0_5.log 2>&1) || echo "assembler g0_5 : échec"
grep -E "^bilan" $O/criteres/assembler_g0_5.log
for g in $(seq 1 17); do
  a=$(( 6 * (g - 1) )); b=$(( a + 5 )); [ $b -gt 99 ] && b=99
  d=/tmp/c5_$a; rm -rf $d
  python3 -I $B/tool/kr1_securite.py --extraire $d $P/km8_g${a}_${b}_partie_1_sur_2.json.gz $P/km8_g${a}_${b}_partie_2_sur_2.json.gz > /dev/null
  (cd $R && python3 -m banc.calibration_grappes $d $O/critere5/calibration_grappes_g${a}_${b}.json > $O/critere5/g${a}_${b}.log 2>&1) || echo "critère 5 groupe $a-$b : échec"
  rm -rf $d
done
python3 -I $B/tool/km2c3_comparer.py --python $O/py_travail --dart $P --sortie $O/comparaison/comparaison_saisons_km8.json --md $O/comparaison/COMPARAISON_SAISONS_KM8.md
(cd $R && python3 -m banc.km7_garde --nom verse --sortie $O/km8/garde_verse.json $O/py_verse) || echo "garde verse : échec"
(cd $R && python3 -m banc.km7_garde --nom ordinaire --sortie $O/km8/garde_ordinaire.json $O/py_travail) || echo "garde ordinaire : échec"
find $P -name 'km8_g*' ! -name 'km8_g0_5_*' -delete
rm -rf $O/py_travail $O/py_verse

#!/bin/bash
# Lot KM8, run a : comparaison des variantes sur les graines 0-9 (référence Python, accélérateur C du banc).
#  PART 1-12  : code du lot avec les paramètres de Koach 1.0.9 (266f9626, DEV_params_1_0_9.json) : la base
#  PART 21-32 : Koach 1.0.10 (code et paramètres du lot) ; un recul de l'horloge sur le banc fait planter la
#               saison (DEV_km8_reculs.py) : 0 saison plantée = la garde du temps ne joue jamais sur le banc
#  PART 61    : tests Python de la référence (accélérateur compilé)
root=$PWD
out=$root/out-packages
status=0
A=$root/packages/kalis_adapt
R=$A/reference
mkdir -p $out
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
if [ "$PART" -ge 1 ] && [ "$PART" -le 12 ]; then
  i=$PART
  cp $root/DEV_params_1_0_9.json $R/params/koach_params_v1.json
  cd $R
  start=$(date +%s)
  python3 -m banc.campagne --graines 10 --coeurs 4 --partie $i/12 --travail $out/py_v0 > $out/py_v0_c${i}_sur_12.log 2>&1 || { echo "campagne v0 $i/12 : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  head -1 $out/py_v0_c${i}_sur_12.log
  tail -2 $out/py_v0_c${i}_sur_12.log
elif [ "$PART" -ge 21 ] && [ "$PART" -le 32 ]; then
  i=$((PART-20))
  cd $R
  start=$(date +%s)
  python3 $root/DEV_km8_reculs.py --graines 10 --coeurs 4 --partie $i/12 --travail $out/py_v1 > $out/py_v1_c${i}_sur_12.log 2>&1 || { echo "campagne v1 $i/12 : échec"; status=1; }
  echo "durée : $(( $(date +%s) - start )) s"
  head -1 $out/py_v1_c${i}_sur_12.log
  tail -2 $out/py_v1_c${i}_sur_12.log
elif [ "$PART" = 61 ]; then
  (cd $R && python3 -m pytest tests -q -p no:cacheprovider) > $out/pytest.log 2>&1 || { echo "pytest : échec"; status=1; }
  tail -15 $out/pytest.log
fi
exit $status

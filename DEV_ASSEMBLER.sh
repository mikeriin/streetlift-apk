# Assemblage du run KM8 a : critères de la base (code du lot, paramètres 1.0.9) et de Koach 1.0.10 sur les
# graines 0-9, saisons plantées comptées, puis saisons retirées de ci-out.
O=$PWD/ci-out/packages
R=$PWD/packages/kalis_adapt/reference
mkdir -p $O/km8
export KT_BANC_C=0 PYTHONHASHSEED=0
cp $R/params/koach_params_v1.json $O/km8/params_1_0_10.json
cp $PWD/DEV_params_1_0_9.json $R/params/koach_params_v1.json
(cd $R && python3 -m banc.campagne --graines 10 --coeurs 4 --temps-existants --travail $O/py_v0 --sortie $O/km8/criteres_v0_g0_9.json) > $O/km8/resume_v0.txt 2>&1 || echo "assemblage v0 : échec"
cp $O/km8/params_1_0_10.json $R/params/koach_params_v1.json
(cd $R && python3 -m banc.campagne --graines 10 --coeurs 4 --temps-existants --travail $O/py_v1 --sortie $O/km8/criteres_v1_g0_9.json) > $O/km8/resume_v1.txt 2>&1 || echo "assemblage v1 : échec"
python3 - "$O" > $O/km8/saisons.txt <<'EOF'
import json, os, sys
o = sys.argv[1]
for v in ('py_v0', 'py_v1'):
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
EOF
cat $O/km8/saisons.txt
tail -40 $O/km8/resume_v0.txt
tail -40 $O/km8/resume_v1.txt
rm -rf $O/py_v0 $O/py_v1

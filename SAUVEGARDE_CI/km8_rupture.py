# -*- coding: utf-8 -*-
"""KM8 : briques 6-7 (surveillance de rupture, diagnostic) avec et sans la
fatigue de séance lue sur la note, sur le banc synthétique. Lancé depuis
packages/kalis_adapt/reference :

    python3 km8_rupture.py <sortie.json> <graines> <coeurs> [vrai|faux]
"""
import copy
import multiprocessing
import json
import sys

sys.path.insert(0, '.')

from banc import acceleration  # noqa: E402

acceleration.activer()

from banc import politique_koach  # noqa: E402
from banc import validation_koach as V  # noqa: E402


def main():
    multiprocessing.set_start_method("fork")
    sortie, graines, coeurs, drapeau = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    p = copy.deepcopy(politique_koach.params())
    p['mesure']['fatigue_intra_selon_note'] = (drapeau == 'vrai')
    politique_koach._params = p
    scen = ('reference', 'maladie', 'seances_manquees', 'douleur_coude', 'douleur_epaule')
    coll, ko = V.paralleles(V.collecter, V.jobs(scen, 'abc', graines), coeurs)
    rap = {'drapeau': drapeau, 'graines': graines, 'plantages': ko,
           'bocpd': [l for l in V.mesurer_bocpd(coll) if l['seuil'] in (0.5, 0.6, 0.7)]}
    seuil = p['rupture']['alerte']
    runs, ko2 = V.paralleles(V.conduire, V.jobs(('reference', 'maladie', 'seances_manquees'), 'abc', graines),
                             coeurs, {'seuil': seuil, 'briques': ('surveillance',)})
    rap['plantages'] += ko2
    rap['seuil'] = seuil
    rap['diagnostic'] = V.mesurer_diagnostic(runs)
    with open(sortie, 'w', encoding='utf-8') as f:
        json.dump(rap, f, ensure_ascii=False, indent=1, sort_keys=True)


if __name__ == '__main__':
    main()

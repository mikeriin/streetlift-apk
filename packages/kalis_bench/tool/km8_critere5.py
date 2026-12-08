# -*- coding: utf-8 -*-
"""Lot KM8 : critère 5 de la référence (méthode KM1, `banc.campagne.critere_calibration` : toutes les prévisions
de P(cible atteinte), déciles d'au moins 30 cas) par groupe de 6 graines et sur les 100 graines, depuis les 34 parts
Dart d'une campagne (`km2.dart --partie h/2`, fichiers `<préfixe>_g<a>_<b>_partie_<h>_sur_2.json.gz`), extraites
par `kr1_securite.py --extraire`. Données du banc synthétique seulement.

    python3 -I tool/km8_critere5.py <dossier des parts> <préfixe> <sortie.json>

Sortie : par groupe, la mesure (écart max), n, l'erreur pondérée sur tous les cas et les déciles ; sur les 100
graines, les mêmes et la variante « une prévision par cible » (4 semaines avant, mesure de C13.11.2).
"""
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
REFERENCE = os.path.normpath(os.path.join(ICI, '..', '..', 'kalis_adapt', 'reference'))
sys.path.insert(0, REFERENCE)

from banc import campagne  # noqa: E402


def saisons(dossier):
    ok = []
    for f in sorted(glob.glob(os.path.join(dossier, '*__*__*__*.json'))):
        if os.path.basename(f).startswith('mauvais_jour'):
            continue
        with open(f, encoding='utf-8') as fh:
            r = json.load(fh)
        if 'plantage' in r:
            continue
        ok.append({'saison': r['saison'], 'calibration': r['calibration']})
    return ok


def resume(ok):
    c = campagne.critere_calibration(ok, False)
    pc = c['detail']['par_cible']
    return {'saisons': len(ok), 'mesure': c['mesure'], 'n': c['n'],
            'erreur_ponderee': pc['erreur_ponderee_tous_cas'], 'deciles': pc['deciles'],
            'une_prevision_par_cible': pc['une_prevision_par_cible']}


def main(argv):
    parts, prefixe, sortie = argv
    res = {'methode': __doc__.split('\n\n')[0], 'groupes': {}}
    tous = []
    with tempfile.TemporaryDirectory() as tmp:
        for g in range(17):
            a = 6 * g
            b = min(a + 5, 99)
            d = os.path.join(tmp, 'g%d' % a)
            fs = [os.path.join(parts, '%s_g%d_%d_partie_%d_sur_2.json.gz' % (prefixe, a, b, h)) for h in (1, 2)]
            subprocess.run([sys.executable, '-I', os.path.join(ICI, 'kr1_securite.py'), '--extraire', d] + fs,
                           check=True, stdout=subprocess.DEVNULL)
            ok = saisons(d)
            shutil.rmtree(d)
            r = resume(ok)
            res['groupes']['%d-%d' % (a, b)] = r
            print('%s graines %d-%d : %d saisons, écart max %.4f, n %d, erreur pondérée %.4f'
                  % (prefixe, a, b, r['saisons'], r['mesure'], r['n'], r['erreur_ponderee']), flush=True)
            tous.extend(ok)
    res['cent_graines'] = resume(tous)
    r = res['cent_graines']
    print('%s 100 graines : %d saisons, écart max %.4f, n %d, erreur pondérée %.4f, une prévision par cible %.4f'
          % (prefixe, r['saisons'], r['mesure'], r['n'], r['erreur_ponderee'], r['une_prevision_par_cible']['ecart_max']))
    with open(sortie, 'w', encoding='utf-8') as f:
        json.dump(res, f, indent=1, ensure_ascii=False, sort_keys=True)
        f.write('\n')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))

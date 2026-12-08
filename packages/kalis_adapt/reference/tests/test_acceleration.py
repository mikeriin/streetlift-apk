# -*- coding: utf-8 -*-
"""Lot KM8 : accélérateur C du banc (`banc/_kt_num.c`, `banc/acceleration.py`).

Le module compilé doit rendre, AU BIT PRÈS, ce que rendent `erfc`,
`norm_ppf` et `Mulberry32` de `koach/numerique.py` ; une campagne accélérée
doit écrire les mêmes saisons qu'une campagne en Python pur (hors
`duree_s`) ; une empreinte fausse désactive l'accélérateur.

Ignoré si le module n'est pas compilé :

    gcc -O2 -fno-fast-math -ffp-contract=off -fPIC -shared $(python3-config --includes) \
        banc/_kt_num.c -o banc/_kt_num$(python3-config --extension-suffix) -lm
"""
import importlib.util
import json
import math
import os
import struct
import subprocess
import sys
import tempfile

import pytest

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if RACINE not in sys.path:
    sys.path.insert(0, RACINE)

try:
    from banc import _kt_num as K
except ImportError:  # module non compilé : tout le fichier est ignoré
    K = None

pytestmark = pytest.mark.skipif(K is None, reason='banc/_kt_num non compilé (voir la docstring)')


def _numerique_pur():
    """Copie FRAÎCHE de koach/numerique.py, chargée sous un autre nom : jamais
    celle qu'un `acceleration.activer()` aurait remplacée dans ce processus."""
    chemin = os.path.join(RACINE, 'koach', 'numerique.py')
    spec = importlib.util.spec_from_file_location('_numerique_pur_km8', chemin)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _bits(x):
    return struct.pack('<d', x)


def _egaux_au_bit(f, g, xs):
    """Nombre d'écarts au bit près entre f et g sur xs (et le premier)."""
    n = 0
    premier = None
    for x in xs:
        a, b = f(x), g(x)
        if _bits(a) != _bits(b):
            n += 1
            if premier is None:
                premier = (x, a, b)
    return n, premier


def _entrees_erfc(gen):
    """x de -40 à 40 : grille régulière, autour de 0 et de la frontière |x| = 2
    (changement de méthode), et tirages uniformes."""
    xs = [-40.0 + 80.0 * k / 199999.0 for k in range(200000)]
    xs += [s * 10.0 ** e for e in range(-300, 2) for s in (-1.0, 1.0)]
    xs += [2.0 + d * k * 1e-12 for k in range(2000) for d in (-1.0, 1.0)]
    xs += [-2.0 + d * k * 1e-12 for k in range(2000) for d in (-1.0, 1.0)]
    xs += [0.0, -0.0, 2.0, -2.0, 40.0, -40.0, 1e-320, -1e-320]
    xs += [(gen.next() - 0.5) * 80.0 for _ in range(150000)]
    xs += [(gen.next() - 0.5) * 8.0 for _ in range(50000)]
    return xs


def _entrees_ppf(gen):
    """p dans ]0, 1[ : queue basse de 1e-12 à 0,02425 (log-uniforme), centre,
    queue haute symétrique, frontières des trois régions et bornes."""
    ps = []
    lo, hi = math.log(1e-12), math.log(0.02425)
    for k in range(200000):
        p = math.exp(lo + (hi - lo) * k / 199999.0)
        ps.append(p)
        ps.append(1.0 - p)
    ps += [0.02425 + d * k * 1e-15 for k in range(1000) for d in (-1.0, 1.0)]
    ps += [1.0 - 0.02425 + d * k * 1e-15 for k in range(1000) for d in (-1.0, 1.0)]
    ps += [k / 200001.0 for k in range(1, 200001)]
    ps += [gen.next() for _ in range(100000)]
    # Bornes et hors domaine (rendus ±inf sans calcul). Pas de p sous 1e-12 :
    # `gauss` le borne là, et le Python pur déborderait (exp(x²/2)).
    ps += [0.0, 1.0, -0.5, 1.5, 0.5, 1e-12, 1.0 - 1e-12]
    return ps


def test_fonctions_identiques_au_bit():
    """Au moins 1 000 000 de valeurs comparées au bit près, queues comprises."""
    pur = _numerique_pur()
    gen = pur.Mulberry32(20261208)
    xs = _entrees_erfc(gen)
    ps = _entrees_ppf(gen)
    assert len(xs) + len(ps) >= 1000000
    assert min(xs) == -40.0 and max(xs) == 40.0
    assert min(p for p in ps if p > 0) < 1e-12 + 1e-24
    n, premier = _egaux_au_bit(pur.erfc, K.erfc, xs)
    assert n == 0, 'erfc : %d écarts, premier %r' % (n, premier)
    n, premier = _egaux_au_bit(pur.norm_ppf, K.norm_ppf, ps)
    assert n == 0, 'norm_ppf : %d écarts, premier %r' % (n, premier)
    # norm_cdf passe par erfc : vérifiée à travers la version Python qui
    # appelle l'erfc compilée (c'est ainsi que la campagne l'exécute).
    cdf_c = lambda a: 0.5 * K.erfc(-a / pur.SQRT2)  # noqa: E731
    n, premier = _egaux_au_bit(pur.norm_cdf, cdf_c, xs[::4])
    assert n == 0, 'norm_cdf : %d écarts, premier %r' % (n, premier)


def test_mulberry32_identique():
    """200 graines × 5 000 tirages (next puis gauss en alternance) : état et
    valeur identiques à chaque tirage."""
    pur = _numerique_pur()
    graines = [0, 1, 2, 0x6D2B79F5, 0xFFFFFFFF, 0x80000000] + [pur.fnv1a32('km8-%d' % k) for k in range(194)]
    assert len(graines) == 200
    for g in graines:
        a = pur.Mulberry32(g)
        s = a.state
        for k in range(5000):
            if k % 2 == 0:
                va = a.next()
                s, vb = K.next(s)
            else:
                va = a.gauss()
                s, vb = K.gauss(s)
            assert s == a.state, 'graine %d, tirage %d : état %d / %d' % (g, k, s, a.state)
            assert _bits(va) == _bits(vb), 'graine %d, tirage %d : %r / %r' % (g, k, va, vb)


def _campagne(travail, accel):
    env = dict(os.environ)
    env['PYTHONHASHSEED'] = '0'
    env['KT_BANC_C'] = '1' if accel else '0'
    cmd = [sys.executable, '-m', 'banc.campagne', '--profils', 'street_01_debutant_complet',
           '--scenarios', 'reference', '--verites', 'abc', '--graines', '1', '--coeurs', '1',
           '--partie', '1/1', '--travail', travail]
    r = subprocess.run(cmd, cwd=RACINE, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       universal_newlines=True, timeout=1800)
    assert r.returncode == 0, r.stdout[-3000:]
    return r.stdout


def _saisons(travail):
    out = {}
    for racine, _, fichiers in os.walk(travail):
        for f in fichiers:
            if f.endswith('.json') and '__' in f:
                with open(os.path.join(racine, f), encoding='utf-8') as h:
                    out[f] = json.load(h)
    return out


def _sans_duree(x):
    if isinstance(x, dict):
        return {k: _sans_duree(v) for k, v in x.items() if k != 'duree_s'}
    if isinstance(x, list):
        return [_sans_duree(v) for v in x]
    return x


def test_trois_saisons_identiques():
    """Trois saisons (street_01, référence, vérités a, b, c, graine 0)
    calculées par deux sous-processus, sans puis avec l'accélérateur :
    fichiers identiques hors `duree_s`."""
    with tempfile.TemporaryDirectory() as d:
        sortie_pur = _campagne(os.path.join(d, 'pur'), False)
        sortie_c = _campagne(os.path.join(d, 'c'), True)
        assert 'accélérateur C du banc : inactif' in sortie_pur
        assert 'accélérateur C du banc : actif' in sortie_c
        a, b = _saisons(os.path.join(d, 'pur')), _saisons(os.path.join(d, 'c'))
    assert len(a) == 3 and sorted(a) == sorted(b)
    for nom in a:
        assert 'plantage' not in a[nom], nom
        assert json.dumps(_sans_duree(a[nom]), sort_keys=True) == json.dumps(_sans_duree(b[nom]), sort_keys=True), nom


def test_empreinte_fausse_desactive(monkeypatch):
    """Sources remplacées différentes de celles qui ont été vérifiées :
    l'accélérateur reste inactif et ne touche à rien."""
    from banc import acceleration
    from koach import numerique as nu
    avant = (nu.erfc, nu.norm_ppf, nu.Mulberry32.next, nu.Mulberry32.gauss)
    etat = acceleration.ETAT
    try:
        monkeypatch.setenv('KT_BANC_C', '1')
        monkeypatch.setattr(acceleration, 'EMPREINTE', '0' * 64)
        assert acceleration.activer() is False
        assert 'a changé' in acceleration.ETAT
        assert (nu.erfc, nu.norm_ppf, nu.Mulberry32.next, nu.Mulberry32.gauss) == avant
        monkeypatch.setenv('KT_BANC_C', '0')
        assert acceleration.activer() is False
        assert 'KT_BANC_C absent' in acceleration.ETAT
    finally:
        acceleration.ETAT = etat


def test_empreinte_a_jour():
    """L'empreinte inscrite est celle des sources de koach/numerique.py :
    une modification de erfc, norm_cdf, norm_ppf ou Mulberry32 doit être
    reportée dans _kt_num.c, revérifiée, puis seulement l'empreinte."""
    from banc import acceleration
    assert acceleration.empreinte_sources() == acceleration.EMPREINTE


def test_autotest_au_bit():
    """Le module compilé passe l'autotest d'activation ; un module dont une
    fonction diffère d'un ulp (contraction en FMA, autre architecture) est
    refusé et l'accélérateur reste inactif sans rien toucher."""
    import types
    from banc import acceleration
    from koach import numerique as nu
    assert acceleration.autotest(K) is None
    faux = types.SimpleNamespace(erfc=lambda x: math.nextafter(K.erfc(x), 1.0) if x == 0.5 else K.erfc(x),
                                 norm_ppf=K.norm_ppf, next=K.next, gauss=K.gauss)
    assert acceleration.autotest(faux) == 'erfc(0.5)'
    faux2 = types.SimpleNamespace(erfc=K.erfc, norm_ppf=K.norm_ppf, next=K.next,
                                  gauss=lambda s: (lambda r: (r[0], r[1] + 1e-12))(K.gauss(s)))
    assert acceleration.autotest(faux2).startswith('Mulberry32(0)')
    avant = (nu.erfc, nu.norm_ppf, nu.Mulberry32.next, nu.Mulberry32.gauss)
    etat = acceleration.ETAT
    import banc
    try:
        import pytest as _p
        mp = _p.MonkeyPatch()
        mp.setenv('KT_BANC_C', '1')
        mp.setattr(banc, '_kt_num', faux, raising=False)
        mp.setitem(sys.modules, 'banc._kt_num', faux)
        assert acceleration.activer() is False
        assert 'bit près' in acceleration.ETAT
        assert (nu.erfc, nu.norm_ppf, nu.Mulberry32.next, nu.Mulberry32.gauss) == avant
    finally:
        mp.undo()
        acceleration.ETAT = etat

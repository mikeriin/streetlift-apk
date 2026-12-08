# -*- coding: utf-8 -*-
"""Accélérateur C du banc (lot KM8).

Pour la campagne seulement, remplace erfc, norm_ppf et Mulberry32.next/gauss
de koach/numerique.py par banc/_kt_num.c, qui fait les mêmes opérations dans
le même ordre (IEEE 754, sans FMA) : résultats identiques au bit près.
koach/ n'est pas modifié ; le portage Dart n'est pas concerné.

Actif seulement si KT_BANC_C=1, si le module compilé s'importe et si les
sources Python remplacées sont exactement celles qui ont été vérifiées
(EMPREINTE). Sinon : Python pur, mêmes résultats, plus lent."""
import hashlib
import inspect
import os
import struct

# SHA-256 des sources de erfc, norm_cdf, norm_ppf et Mulberry32 (Koach 1.0.9,
# moteurs 266f9626). À recalculer seulement après une nouvelle vérification.
EMPREINTE = 'af4b6fa7337c0d316e5adba390cbf660f641fdade36e45c3a2b530f1465a8e1a'
ETAT = 'inactif (non demandé)'


def _numerique_neuf(fonction):
    """[fonction] appliquée à une copie neuve de koach/numerique.py (jamais
    les fonctions déjà remplacées par l'accélérateur dans le processus)."""
    import importlib.util
    import sys
    from koach import numerique
    nom = '_kt_numerique_source'
    spec = importlib.util.spec_from_file_location(nom, numerique.__file__)
    nu = importlib.util.module_from_spec(spec)
    sys.modules[nom] = nu  # inspect retrouve le fichier d'une classe par son module
    try:
        spec.loader.exec_module(nu)
        return fonction(nu)
    finally:
        sys.modules.pop(nom, None)


def empreinte_sources():
    """SHA-256 des sources de erfc, norm_cdf, norm_ppf et Mulberry32, lues
    dans une copie neuve de koach/numerique.py : juste même quand
    l'accélérateur est déjà branché dans le processus (fonctions remplacées,
    tests lancés avec KT_BANC_C=1)."""
    src = _numerique_neuf(lambda nu: ''.join(
        inspect.getsource(f) for f in (nu.erfc, nu.norm_cdf, nu.norm_ppf, nu.Mulberry32)))
    return hashlib.sha256(src.encode()).hexdigest()


def _bits(x):
    return struct.pack('<d', x)


def autotest(K):
    """Le module compilé rend-il, au bit près, les valeurs de Python ?
    erfc sur [−32 ; 32] au pas de 1/64 et dans les queues, norm_ppf sur
    ]0 ; 1[ au pas de 1/4096 et dans les queues, Mulberry32 (next et gauss,
    2 000 tirages) pour six graines. Couvre les drapeaux de compilation
    (contraction en FMA, `-ffast-math`, autre architecture) et les
    constantes du module, que l'empreinte des sources ne voit pas. Les
    valeurs attendues viennent d'une copie neuve de koach/numerique.py :
    l'autotest prouve quelque chose même accélérateur déjà branché."""
    return _numerique_neuf(lambda nu: _autotest(K, nu))


def _autotest(K, nu):
    xs = [i / 64.0 for i in range(-2048, 2049)] + [-40.0, -27.9, 26.6, 27.2, 38.5, 1e-300, -1e-300, 5e-324]
    for x in xs:
        if _bits(K.erfc(x)) != _bits(nu.erfc(x)):
            return 'erfc(%r)' % x
    ps = [k / 4096.0 for k in range(1, 4096)] + [1e-300, 1e-100, 1e-20, 1e-12, 1e-6, 0.02425, 0.97575,
                                                1 - 1e-6, 1 - 1e-12, 1 - 2.0 ** -53]
    for p in ps:
        if _bits(K.norm_ppf(p)) != _bits(nu.norm_ppf(p)):
            return 'norm_ppf(%r)' % p
    for graine in (0, 1, 7, 12345, 2 ** 31 - 1, 2 ** 32 - 1):
        r = nu.Mulberry32(graine)
        etat = r.state
        for i in range(2000):
            if i % 2:
                attendu = r.gauss()
                etat, v = K.gauss(etat)
            else:
                attendu = r.next()
                etat, v = K.next(etat)
            if etat != r.state or _bits(v) != _bits(attendu):
                return 'Mulberry32(%d), tirage %d' % (graine, i)
    return None


def activer():
    """Branche l'accélérateur si possible ; renvoie True s'il est actif."""
    global ETAT
    if os.environ.get('KT_BANC_C') != '1':
        ETAT = 'inactif (KT_BANC_C absent)'
        return False
    try:
        from banc import _kt_num as K
    except ImportError as e:
        ETAT = 'inactif (module non compilé : %s)' % e
        return False
    if empreinte_sources() != EMPREINTE:
        ETAT = "inactif (koach/numerique.py a changé : refaire la vérification, puis l'empreinte)"
        return False
    ecart = autotest(K)
    if ecart is not None:
        ETAT = 'inactif (module compilé différent de Python au bit près : %s ; recompiler avec ' \
               '-O2 -fno-fast-math -ffp-contract=off)' % ecart
        return False
    from koach import numerique as nu
    import koach.modele
    import koach.planification
    import koach.seance
    nu.erfc = K.erfc
    for m in (nu, koach.seance, koach.planification, koach.modele):
        m.norm_ppf = K.norm_ppf

    def _next(self):
        self.state, v = K.next(self.state)
        return v

    def _gauss(self):
        self.state, v = K.gauss(self.state)
        return v

    nu.Mulberry32.next = _next
    nu.Mulberry32.gauss = _gauss
    ETAT = 'actif'
    return True

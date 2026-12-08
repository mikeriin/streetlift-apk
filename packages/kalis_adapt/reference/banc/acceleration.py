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

# SHA-256 des sources de erfc, norm_cdf, norm_ppf et Mulberry32 (Koach 1.0.9,
# moteurs 266f9626). À recalculer seulement après une nouvelle vérification.
EMPREINTE = 'af4b6fa7337c0d316e5adba390cbf660f641fdade36e45c3a2b530f1465a8e1a'
ETAT = 'inactif (non demandé)'


def empreinte_sources():
    """SHA-256 des sources de erfc, norm_cdf, norm_ppf et Mulberry32, lues
    dans une copie neuve de koach/numerique.py : juste même quand
    l'accélérateur est déjà branché dans le processus (fonctions remplacées,
    tests lancés avec KT_BANC_C=1)."""
    import importlib.util
    import sys
    from koach import numerique
    nom = '_kt_numerique_source'
    spec = importlib.util.spec_from_file_location(nom, numerique.__file__)
    nu = importlib.util.module_from_spec(spec)
    sys.modules[nom] = nu  # inspect retrouve le fichier d'une classe par son module
    try:
        spec.loader.exec_module(nu)
        src = ''.join(inspect.getsource(f) for f in (nu.erfc, nu.norm_cdf, nu.norm_ppf, nu.Mulberry32))
    finally:
        sys.modules.pop(nom, None)
    return hashlib.sha256(src.encode()).hexdigest()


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

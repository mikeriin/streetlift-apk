# -*- coding: utf-8 -*-
"""Lot KM8 (contrôle seulement, jamais sur moteurs) : campagne Python dont
chaque recul de l'horloge du journal ou séance hors ordre (garde du temps de
Koach 1.0.10) fait planter la saison. Le banc verse un journal monotone : 0 saison plantée
attendue. Lancé depuis packages/kalis_adapt/reference."""
import os
import sys

sys.path.insert(0, os.getcwd())

from koach import moteur  # noqa: E402

_origine = moteur.Koach._jour_monotone


def _garde(self, jour, seance):
    avant = (self.horloge['reculs'], self.horloge['hors_ordre'])
    j = _origine(self, jour, seance)
    if (self.horloge['reculs'], self.horloge['hors_ordre']) != avant:
        raise RuntimeError('KM8 : journal non monotone sur le banc (%r, jour %r)' % (self.horloge, jour))
    return j


moteur.Koach._jour_monotone = _garde

from banc import campagne  # noqa: E402

sys.exit(campagne.main(sys.argv[1:]))

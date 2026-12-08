# -*- coding: utf-8 -*-
"""Fixture de parité du lot KM8 (Koach 1.0.10) pour le portage Dart
(`test/koach_km8_test.dart`, parité à 1e-9) : scénarios synthétiques de
`tests/test_km8.py` (garde du temps du journal, journal réparé, coupure
longue avec rattrapage, seuil de 14 jours, fatigue de séance lue sur la
note, négatifs) déroulés pas à pas. Les pas d'avant la coupure ne gardent
pas leurs sorties (fichier plus court) ; ceux d'après les gardent toutes.

    python3 fixtures/generer_km8.py              # écrit ../test/fixtures/km8/km8.json
    python3 fixtures/generer_km8.py --verifier   # échoue s'il n'est pas à jour

(depuis `packages/kalis_adapt/reference/`). Même codage que `generer.py`
(JSON compact, clés triées, flottants en `repr`). Données synthétiques
seulement (C17.33).
"""
import argparse
import copy
import gzip
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(ICI))

from fixtures.generer import propre  # noqa: E402
from koach.moteur import Koach  # noqa: E402

with open(os.path.join(ICI, '..', 'params', 'koach_params_v1.json'), encoding='utf-8') as f:
    PARAMS = json.load(f)
with open(os.path.join(ICI, '..', 'qualites', 'vecteurs_qualites_v1.json'), encoding='utf-8') as f:
    FICHES = json.load(f)['exercices']
with gzip.open(os.path.join(ICI, '..', 'donnees', 'catalogue_infos.json.gz'), 'rt', encoding='utf-8') as f:
    INFOS = json.load(f)['exercises']

SQ = 'mu-back-squat-barre-basse'
DL = 'sl-dips-leste'
TR = 'sw-traction-pronation'
GRILLES = {SQ: {'pas': 2.5, 'minimum': 20.0, 'halteres': False},
           DL: {'pas': 1.25, 'minimum': 0.0, 'halteres': False}}
ROLES = {'s1': 'main', 's2': 'secondary'}
PROFIL = {'niveau': 2, 'sexe': 'male', 'poids_kg': 75.0, 'declares': {SQ: ['one_rm_kg', 140.0]},
          'zones_fragiles': []}


def items():
    return [{'slotId': 's1', 'exerciseId': SQ, 'kind': 'work', 'sets': 4, 'repsLow': 5, 'repsHigh': 5,
             'targetFlames': 7, 'restSeconds': 180},
            {'slotId': 's2', 'exerciseId': TR, 'kind': 'work', 'sets': 3, 'repsLow': 6, 'repsHigh': 8,
             'targetFlames': 7, 'restSeconds': 120}]


class Scenario(object):
    """Koach dont chaque pas est noté, avec sa sortie quand [noter] est
    vrai. [mesure] : valeurs de `params['mesure']` remplacées (le test Dart
    les remplace de même)."""

    def __init__(self, nom, mesure=None):
        self.nom = nom
        self.mesure = mesure or {}
        p = copy.deepcopy(PARAMS)
        for k, v in self.mesure.items():
            if v is None:
                p['mesure'].pop(k, None)
            else:
                p['mesure'][k] = v
        self.k = Koach(p, FICHES, copy.deepcopy(PROFIL))
        self.etapes = []
        self.noter = False

    def observe(self, e):
        e = copy.deepcopy(e)
        self.k.observe(copy.deepcopy(e))
        self.etapes.append({'op': 'observe', 'e': e})

    def plan(self, c):
        c = copy.deepcopy(c)
        r = self.k.plan(copy.deepcopy(c))
        et = {'op': 'plan', 'c': c}
        if self.noter:
            et['sortie'] = propre(r)
            et['raisons'] = propre(self.k.explain())
        self.etapes.append(et)
        return r

    def remplacants(self, demande):
        r = self.k.remplacants(INFOS, copy.deepcopy(demande))
        self.etapes.append({'op': 'remplacants', 'demande': copy.deepcopy(demande), 'sortie': propre(r)})
        return r

    def posterior(self):
        self.etapes.append({'op': 'posterior', 'sortie': propre(self.k.posterior())})

    def json(self):
        return {'nom': self.nom, 'profil': PROFIL, 'mesure': self.mesure, 'etapes': self.etapes}


def seance(s, jour, manquees=None):
    contexte = {'semaine': jour // 7, 'genre': 'accumulation'}
    if manquees:
        contexte['manquees'] = manquees
    s.observe({'type': 'seance_debut', 'jour': jour, 'bilan': {'overall': 4, 'pains': []}, 'contexte': contexte})
    r = s.plan({'horizon': 'seance', 'items': items(), 'grilles': GRILLES, 'zones': {}, 'roles': ROLES})
    faites = []
    for it in r['items']:
        for i in range(int(it['sets'])):
            c = s.plan({'horizon': 'serie', 'item': it, 'index': i, 'faites': []})
            if c is None:
                break
            x = {'exerciseId': it['exerciseId'], 'slotId': it['slotId'], 'setIndex': i, 'kind': 'work',
                 'reps': c.get('repsHigh') or 5, 'externalLoadKg': c.get('loadKg'), 'flames': 7,
                 'failed': False, 'target': {'repsLow': c.get('repsLow'), 'repsHigh': c.get('repsHigh'),
                                             'flames': 7}, 'restSeconds': it.get('restSeconds')}
            s.observe({'type': 'serie', 'serie': x})
            faites.append(x)
    s.observe({'type': 'seance_fin', 'jour': jour, 'douleurs': None, 'seance': {'sets': faites}})
    return r


def avant_coupure(s, dernier, debut=0):
    """Deux séances par semaine (jours 0 et 3 de la semaine) de [debut] à
    [dernier], fins de semaine comprises."""
    semaine = debut // 7
    for jour in range(debut, dernier + 1):
        if jour % 7 not in (0, 3) and jour != dernier:
            continue
        while jour // 7 > semaine:
            semaine += 1
            s.observe({'type': 'semaine_fin', 'jour': 7 * semaine, 'semaine': semaine - 1})
        seance(s, jour)
    return semaine


def series(s, flammes, echec=False):
    s.observe({'type': 'seance_debut', 'jour': 0, 'bilan': None, 'contexte': {'semaine': 0}})
    for i, f in enumerate(flammes):
        s.observe({'type': 'serie', 'serie': {
            'exerciseId': TR, 'slotId': 's2', 'setIndex': i, 'kind': 'work', 'reps': 8, 'externalLoadKg': None,
            'flames': f, 'failed': echec, 'target': {'repsLow': 6, 'repsHigh': 8, 'flames': 7},
            'restSeconds': 120}})
        s.posterior()


def scenarios():
    out = []
    # 1-2 : reprise versée dans le passé (jour 113 après des fins de semaine
    # jusqu'au jour 140), puis le même journal réparé (reprise au jour 140).
    for nom, reprise in (('recul_reprise', 113), ('journal_repare', 140)):
        s = Scenario(nom)
        sem = avant_coupure(s, 112, 84)
        for w in range(sem + 1, 21):
            s.observe({'type': 'semaine_fin', 'jour': 7 * w, 'semaine': w - 1})
        s.noter = True
        s.posterior()
        seance(s, reprise)
        s.posterior()
        seance(s, reprise + 3)
        s.posterior()
        out.append(s)
    # 3 : reculs successifs cumulés (fins de semaine versées en avance deux
    # fois).
    s = Scenario('reculs_successifs')
    avant_coupure(s, 30)
    s.noter = True
    for w in (5, 6):
        s.observe({'type': 'semaine_fin', 'jour': 7 * w, 'semaine': w - 1})
    seance(s, 31)
    s.posterior()
    s.observe({'type': 'semaine_fin', 'jour': 49, 'semaine': 6})
    for j in (33, 36):
        seance(s, j)
        s.posterior()
    out.append(s)
    # 3 bis : séance oubliée saisie après coup (hors ordre), puis la suite.
    s = Scenario('hors_ordre')
    avant_coupure(s, 108, 84)
    s.noter = True
    for j in (88, 110):
        seance(s, j)
        s.posterior()
    out.append(s)
    # 4 : coupure longue, journal monotone, rattrapage des séances manquées.
    s = Scenario('coupure_rattrapage')
    sem = avant_coupure(s, 112, 84)
    manquees = []
    for jour in range(115, 141):
        while jour // 7 > sem:
            sem += 1
            s.observe({'type': 'semaine_fin', 'jour': 7 * sem, 'semaine': sem - 1})
        if jour % 7 in (0, 3):
            s.observe({'type': 'seance_manquee', 'jour': jour, 'semaine': jour // 7})
            manquees.append({'semaine': jour // 7, 'genre': 'accumulation', 'items': items()})
    s.noter = True
    s.posterior()
    seance(s, 141, manquees=manquees)
    s.posterior()
    for j in (144, 149):
        seance(s, j)
        s.posterior()
    out.append(s)
    # 5-6 : 13 jours (pas de coupure) et 14 jours (coupure).
    for ecart in (13, 14):
        s = Scenario('ecart_%d_jours' % ecart)
        avant_coupure(s, 49, 28)
        s.noter = True
        seance(s, 49 + ecart)
        s.posterior()
        out.append(s)
    # 7-10 : fatigue de séance lue sur la note (clé vraie, fausse, absente).
    for nom, mesure in (('fatigue_note', {}), ('fatigue_posterior', {'fatigue_intra_selon_note': False}),
                        ('fatigue_cle_absente', {'fatigue_intra_selon_note': None})):
        s = Scenario(nom, mesure)
        s.noter = True
        series(s, [7, 9, 10, 3, None, 8, 5])
        out.append(s)
    s = Scenario('fatigue_echec')
    s.noter = True
    series(s, [7, 7], echec=True)
    out.append(s)
    # 11 : négatifs a priori (dip lesté sans ceinture).
    s = Scenario('negatifs')
    item = {'slotId': 'j5.1', 'exerciseId': DL, 'kind': 'work', 'sets': 6, 'repsLow': 3, 'repsHigh': 3,
            'targetFlames': 7, 'restSeconds': 0}
    s.remplacants({'exerciseId': DL, 'item': item, 'role': 'main', 'niveau': 2,
                   'raison': {'code': 'pas_de_materiel', 'materiel': ['ceinture de lest']}})
    s.remplacants({'exerciseId': 'sw-traction-pronation', 'item': items()[1], 'role': 'accessory',
                   'niveau': 2, 'raison': {'code': 'trop_dur'}, 'par_etiquette': 40, 'limite': 200})
    # Ligne servie d'un négatif jamais mesuré à la place d'une traction 8-10.
    s.noter = True
    s.observe({'type': 'seance_debut', 'jour': 0, 'bilan': None, 'contexte': {'semaine': 0}})
    tr = dict(items()[1], repsLow=8, repsHigh=10, exerciseId='sw-traction-negative',
              remplace={'exerciseId': TR, 'raison': 'trop_dur'})
    s.plan({'horizon': 'seance', 'items': [items()[0], tr], 'grilles': GRILLES, 'zones': {}, 'roles': ROLES})
    out.append(s)
    return [x.json() for x in out]


def ecrire():
    from fixtures.generer import texte
    return texte(propre({'version': PARAMS.get('version'), 'scenarios': scenarios()}))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--verifier', action='store_true')
    a = ap.parse_args(argv)
    chemin = os.path.join(ICI, '..', '..', 'test', 'fixtures', 'km8', 'km8.json')
    texte = ecrire()
    if a.verifier:
        with open(chemin, encoding='utf-8') as f:
            if f.read() != texte:
                print('test/fixtures/km8/km8.json pas à jour')
                return 1
        print('test/fixtures/km8/km8.json à jour')
        return 0
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    with open(chemin, 'w', encoding='utf-8') as f:
        f.write(texte)
    print('écrit', chemin)
    return 0


if __name__ == '__main__':
    sys.exit(main())

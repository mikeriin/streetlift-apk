# -*- coding: utf-8 -*-
"""Lot KM8 (Koach 1.0.10, DECISIONS_CP.md C17.57 ; CHANGEMENTS_1_0_10.md) :

1. garde du temps du journal : une séance versée avant le jour le plus
   avancé déjà vu (fin de semaine ou séance) est posée à ce jour, le
   décalage est gardé pour la suite et compté (`Koach.horloge`,
   `posterior()['horloge']`) ; le plan et l'état sont ceux du journal réparé
   (reprise datée au jour le plus avancé) ; un journal monotone ne change
   pas (décalage nul) ;
2. coupure longue sur un journal monotone : séances manquées versées en
   rattrapage, fins de semaine de la coupure, reprise après 14 jours ou
   plus : séries réduites et raison `koach.reprise_coupure` toute la semaine
   du retour, aucune série repère ni test, horloge du modèle au jour de la
   reprise ; 13 jours ne sont pas une coupure ;
3. fatigue de séance lue sur la note fermée (`mesure.
   fatigue_intra_selon_note`) ; note ouverte, échec ou série sans note :
   comme 1.0.9 ; clé absente : 1.0.9 exactement ;
4. cible de départ a priori des exercices excentriques (C17.56.4) : au plus
   5 répétitions.

Le portage Dart reprend les mêmes cas et les mêmes valeurs
(`test/koach_km8_test.dart`). Données synthétiques seulement (C17.33).
"""
import copy
import gzip
import json
import math
import os

from koach.moteur import Koach
from koach import remplacants as rp

ICI = os.path.dirname(os.path.abspath(__file__))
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


def koach(params=None):
    return Koach(params or PARAMS, FICHES, {'niveau': 2, 'sexe': 'male', 'poids_kg': 75.0,
                                            'declares': {SQ: ('one_rm_kg', 140.0)}, 'zones_fragiles': []})


def items():
    return [{'slotId': 's1', 'exerciseId': SQ, 'kind': 'work', 'sets': 4, 'repsLow': 5, 'repsHigh': 5,
             'targetFlames': 7, 'restSeconds': 180},
            {'slotId': 's2', 'exerciseId': TR, 'kind': 'work', 'sets': 3, 'repsLow': 6, 'repsHigh': 8,
             'targetFlames': 7, 'restSeconds': 120}]


def seance(k, jour, series=True, manquees=None):
    """Une séance : début, plan, séries faites (synthétiques, 7 flammes),
    fin. Renvoie (plan servi, cibles de chaque série)."""
    contexte = {'semaine': jour // 7, 'genre': 'accumulation'}
    if manquees:
        contexte['manquees'] = manquees
    k.observe({'type': 'seance_debut', 'jour': jour, 'bilan': {'overall': 4, 'pains': []}, 'contexte': contexte})
    r = k.plan({'horizon': 'seance', 'items': items(), 'grilles': GRILLES, 'zones': {}, 'roles': ROLES})
    cibles = []
    faites = []
    for it in r['items']:
        for i in range(int(it['sets'])):
            c = k.plan({'horizon': 'serie', 'item': it, 'index': i, 'faites': []})
            if c is None:
                break
            cibles.append(c)
            if not series:
                continue
            s = {'exerciseId': it['exerciseId'], 'slotId': it['slotId'], 'setIndex': i, 'kind': 'work',
                 'reps': c.get('repsHigh') or 5, 'externalLoadKg': c.get('loadKg'), 'flames': 7,
                 'failed': False, 'target': {'repsLow': c.get('repsLow'), 'repsHigh': c.get('repsHigh'),
                                             'flames': 7}, 'restSeconds': it.get('restSeconds')}
            k.observe({'type': 'serie', 'serie': s})
            faites.append(s)
    k.observe({'type': 'seance_fin', 'jour': jour, 'douleurs': None, 'seance': {'sets': faites}})
    return r, cibles


def avant_coupure(k, dernier=112):
    """Seize semaines d'entraînement (deux séances par semaine, jours 0, 3,
    7, 10…), fins de semaine comprises, jusqu'au jour [dernier]."""
    semaine = 0
    for jour in range(0, dernier + 1):
        if jour % 7 not in (0, 3) and jour != dernier:
            continue
        while jour // 7 > semaine:
            semaine += 1
            k.observe({'type': 'semaine_fin', 'jour': 7 * semaine, 'semaine': semaine - 1})
        seance(k, jour)
    return semaine


def raisons(r, code):
    return [x for x in r.get('raisons') or [] if x.get('code') == code]


def sans_horloge(post):
    p = dict(post)
    p.pop('horloge')
    return json.dumps(p, sort_keys=True, default=float)


# ----------------------------------------------------------------------
# 1. Garde du temps du journal
# ----------------------------------------------------------------------
def test_journal_monotone_decalage_nul():
    k = koach()
    avant_coupure(k, 30)
    assert k.horloge == {'decalage': 0, 'reculs': 0, 'dernier_recul': 0, 'hors_ordre': 0}
    assert k.posterior()['horloge'] == k.horloge
    assert k.jour == 30 and k.modele.jour == 30


def test_seance_avant_la_derniere_fin_de_semaine():
    """La reprise du journal réel (KJ1, constat 3) : fins de semaine de la
    coupure versées jusqu'au jour 140, puis séance de reprise datée du jour
    113. Elle est posée au jour 140 : même plan, même état et mêmes cibles
    que le journal réparé (reprise au jour 140), coupure de 28 jours vue."""
    def journal(reprise):
        k = koach()
        s = avant_coupure(k, 112)
        for w in range(s + 1, 21):
            k.observe({'type': 'semaine_fin', 'jour': 7 * w, 'semaine': w - 1})
        r = seance(k, reprise)
        return k, r
    k1, (r1, c1) = journal(113)
    k2, (r2, c2) = journal(140)
    assert k1.horloge == {'decalage': 27, 'reculs': 1, 'dernier_recul': 27, 'hors_ordre': 0}
    assert k2.horloge == {'decalage': 0, 'reculs': 0, 'dernier_recul': 0, 'hors_ordre': 0}
    assert k1.jour == 140 and k1.modele.jour == 140
    assert k1.seances.coupure == 28 and k2.seances.coupure == 28
    assert r1 == r2 and c1 == c2
    assert [x['sets'] for x in r1['items']] == [3, 2]
    assert raisons(r1, 'koach.reprise_coupure')
    assert not any(c.get('repere') for c in c1)
    assert sans_horloge(k1.posterior()) == sans_horloge(k2.posterior())
    # La suite garde les écarts du journal : 3 jours plus tard (116 -> 143).
    r1b, _ = seance(k1, 116)
    r2b, _ = seance(k2, 143)
    assert k1.jour == 143 and r1b == r2b
    assert sans_horloge(k1.posterior()) == sans_horloge(k2.posterior())
    assert k1.posterior()['horloge']['reculs'] == 1


def test_fin_de_semaine_en_retard_ne_recule_pas():
    k = koach()
    avant_coupure(k, 20)
    jour = k.modele.jour
    k.observe({'type': 'semaine_fin', 'jour': 14, 'semaine': 1})
    assert k.modele.jour == jour and k.horloge['reculs'] == 0
    # Deux séances le même jour : pas un recul.
    seance(k, 20)
    assert k.horloge['reculs'] == 0 and k.jour == 20


def test_reculs_successifs_cumules():
    """Fins de semaine versées en avance à deux reprises : chaque séance qui
    suit la dernière séance mais précède la fin de semaine est posée au jour
    le plus avancé, les décalages s'ajoutent."""
    k = koach()
    avant_coupure(k, 30)
    for s in (5, 6):
        k.observe({'type': 'semaine_fin', 'jour': 7 * s, 'semaine': s - 1})
    seance(k, 31)           # 31 < 42
    assert k.horloge == {'decalage': 11, 'reculs': 1, 'dernier_recul': 11, 'hors_ordre': 0} and k.jour == 42
    k.observe({'type': 'semaine_fin', 'jour': 49, 'semaine': 6})   # 49 + 11 = 60
    assert k.modele.jour == 60
    seance(k, 33)           # 33 + 11 = 44 < 60
    assert k.horloge == {'decalage': 27, 'reculs': 2, 'dernier_recul': 16, 'hors_ordre': 0} and k.jour == 60
    seance(k, 36)           # 36 + 27 = 63 : après, pas de recul
    assert k.jour == 63 and k.horloge['reculs'] == 2


def test_seance_saisie_hors_ordre_comme_1_0_9():
    """Une séance oubliée saisie après coup (jour 88 après la séance du jour
    108) garde son jour, sans décalage : la suite du journal n'est pas
    déplacée, le modèle ne recule pas, et la séance suivante (jour 110) ne
    voit pas de fausse coupure (jours de séance gardés dans l'ordre)."""
    k = koach()
    avant_coupure(k, 108)
    seance(k, 88)
    assert k.jour == 88 and k.modele.jour == 108
    assert k.horloge == {'decalage': 0, 'reculs': 0, 'dernier_recul': 0, 'hors_ordre': 1}
    r, _ = seance(k, 110)
    assert k.jour == 110 and k.modele.jour == 110
    assert not raisons(r, 'koach.reprise_coupure')
    # Pas de coupure : séries entières, et la mesure (vrai test) reste permise.
    assert raisons(r, 'koach.vrai_test')
    assert k.seances.jours_seances == sorted(k.seances.jours_seances)
    assert k.horloge['decalage'] == 0


def test_meme_jour_que_la_derniere_seance_apres_fin_de_semaine():
    """Séance recommencée le jour de la dernière séance, une fin de semaine
    versée entre les deux : jour gardé, ni recul ni hors ordre ; la séance
    suivante, au-delà de la fin de semaine, ne recule pas non plus."""
    k = koach()
    avant_coupure(k, 20)
    k.observe({'type': 'semaine_fin', 'jour': 21, 'semaine': 2})
    seance(k, 20)
    assert k.jour == 20 and k.horloge == {'decalage': 0, 'reculs': 0, 'dernier_recul': 0, 'hors_ordre': 0}
    seance(k, 24)
    assert k.jour == 24 and k.horloge['reculs'] == 0


# ----------------------------------------------------------------------
# 2. Coupure longue, journal monotone
# ----------------------------------------------------------------------
def test_coupure_longue_avec_rattrapage():
    """Dernière séance au jour 112, séances manquées versées en rattrapage
    (jours 115 à 136), fins de semaine de la coupure, reprise au jour 141
    (29 jours) : séries réduites toute la semaine du retour, ni série repère
    ni test, horloge du modèle au jour de la reprise ; huit jours après le
    retour, plus de coupure."""
    k = koach()
    s = avant_coupure(k, 112)
    f_avant = k.modele.f_g[0]
    manquees = []
    for jour in range(115, 141):
        while jour // 7 > s:
            s += 1
            k.observe({'type': 'semaine_fin', 'jour': 7 * s, 'semaine': s - 1})
        if jour % 7 in (0, 3):
            k.observe({'type': 'seance_manquee', 'jour': jour, 'semaine': jour // 7})
            manquees.append({'semaine': jour // 7, 'genre': 'accumulation', 'items': items()})
    # Les fins de semaine de la coupure avancent l'horloge : la fatigue
    # rapide d'avant la coupure est retombée.
    assert k.modele.jour == 140 and k.modele.f_g[0] < 0.01 * f_avant
    r, cibles = seance(k, 141, manquees=manquees)
    assert k.horloge['reculs'] == 0 and k.modele.jour == 141
    assert k.seances.coupure == 29
    assert [x['sets'] for x in r['items']] == [3, 2]
    assert raisons(r, 'koach.reprise_coupure')
    assert not any(c.get('repere') for c in cibles)
    assert all(x.get('kind') != 'test' for x in r['items'])
    r2, _ = seance(k, 144)
    assert k.seances.coupure == 29 and [x['sets'] for x in r2['items']] == [3, 2]
    # Huit jours après le retour : plus de coupure ; l'exercice a été refait
    # deux fois depuis le retour (`retour_seances_avant_mesure`), le vrai
    # test du squat revient.
    r3, _ = seance(k, 149)
    assert k.seances.coupure == 0 and not raisons(r3, 'koach.reprise_coupure')
    assert {x['slotId']: x['sets'] for x in r3['items']}['s2'] == 3
    assert raisons(r3, 'koach.vrai_test')


def test_coupure_a_partir_de_14_jours():
    """13 jours sans séance : pas de coupure (Koach y place un vrai test du
    squat, `koach.vrai_test`) ; 14 jours : coupure, séries réduites, aucun
    test."""
    k = koach()
    avant_coupure(k, 49)
    r, _ = seance(k, 62)
    assert k.seances.coupure == 0 and not raisons(r, 'koach.reprise_coupure')
    assert any(x.get('kind') == 'test' for x in r['items'])
    k = koach()
    avant_coupure(k, 49)
    r, _ = seance(k, 63)
    assert k.seances.coupure == 14 and raisons(r, 'koach.reprise_coupure')
    assert [x['sets'] for x in r['items']] == [3, 2]


# ----------------------------------------------------------------------
# 3. Fatigue de séance lue sur la note fermée
# ----------------------------------------------------------------------
def _params(valeur):
    p = copy.deepcopy(PARAMS)
    if valeur is None:
        del p['mesure']['fatigue_intra_selon_note']
    else:
        p['mesure']['fatigue_intra_selon_note'] = valeur
    return p


def _series(k, flammes, echec=False):
    k.observe({'type': 'seance_debut', 'jour': 0, 'bilan': None, 'contexte': {'semaine': 0}})
    for i, f in enumerate(flammes):
        k.observe({'type': 'serie', 'serie': {
            'exerciseId': TR, 'slotId': 's2', 'setIndex': i, 'kind': 'work', 'reps': 8,
            'externalLoadKg': None, 'flames': f, 'failed': echec, 'target': {'repsLow': 6, 'repsHigh': 8,
                                                                            'flames': 7},
            'restSeconds': 120}})
    return k.modele.piste(TR).series_seance


def test_fatigue_de_seance_lue_sur_la_note():
    """Notes fermées à 7, 9 et 10 flammes (centres 2, 1 et 0 répétition) :
    effort de séance exp(-rir_vrai(centre) / intra_rir), biais appris au
    moment de la série."""
    ir = PARAMS['fatigue']['intra_rir']
    for flammes, centre in ((7, 2.0), (9, 1.0), (10, 0.0)):
        k = koach(_params(True))
        eff = _series(k, [flammes])
        attendu = math.exp(-k.modele.rir_vrai(centre) / ir)
        assert abs(eff[0][0] - attendu) < 1e-12 and eff[0][1] == 120, flammes
    assert _series(koach(_params(True)), [10])[0][0] == 1.0


def test_note_ouverte_echec_sans_note_comme_1_0_9():
    for flammes, echec in (([3, 2], False), ([None, None], False), ([7, 7], True)):
        a = _series(koach(_params(True)), flammes, echec)
        b = _series(koach(_params(False)), flammes, echec)
        assert a == b, (flammes, echec)


def test_cle_absente_comme_1_0_9():
    for flammes in ([7, 8, 9], [5, 3, 10]):
        a = koach(_params(None))
        b = koach(_params(False))
        _series(a, flammes)
        _series(b, flammes)
        assert a.modele.piste(TR).series_seance == b.modele.piste(TR).series_seance
        assert sans_horloge(a.posterior()) == sans_horloge(b.posterior())
    # Avec la note, la fatigue laissée par une série dite à 2 en réserve est
    # plus grande que celle de la réserve a posteriori (traction a priori
    # bien au-dessus de 8 répétitions pour ce profil).
    c = koach(_params(True))
    d = koach(_params(False))
    assert _series(c, [7])[0][0] > _series(d, [7])[0][0]


# ----------------------------------------------------------------------
# 4. Cible de départ a priori des exercices excentriques (C17.56.4)
# ----------------------------------------------------------------------
def test_negatifs_au_plus_5_repetitions():
    assert rp.excentrique('sw-dips-negatifs') and rp.excentrique('cd-traction-archer-excentrique-lente')
    assert not rp.excentrique('sw-dips-barres-paralleles')
    k = koach()
    item = {'slotId': 'j5.1', 'exerciseId': DL, 'kind': 'work', 'sets': 6, 'repsLow': 3, 'repsHigh': 3,
            'targetFlames': 7, 'restSeconds': 0}
    r = k.remplacants(INFOS, {'exerciseId': DL, 'item': item, 'role': 'main', 'niveau': 2,
                              'raison': {'code': 'pas_de_materiel', 'materiel': ['ceinture de lest']}})
    dep = {x['exerciseId']: x['depart'] for x in r['remplacants']}
    assert dep['sw-dips-negatifs']['source'] == 'a_priori'
    assert (dep['sw-dips-negatifs']['repsLow'], dep['sw-dips-negatifs']['repsHigh']) == (4, 5)
    # Les autres gardent leur a priori (dips aux barres : plus de 5).
    assert dep['sw-dips-barres-paralleles']['repsHigh'] > 5


def test_negatifs_meme_unite_bornes():
    """Même unité : la plage écrite d'un exercice non excentrique n'est pas
    reprise telle quelle par un négatif jamais mesuré (proposition et ligne
    servie) ; un négatif écrit garde sa plage."""
    k = koach()
    seance(k, 0)
    item = {'slotId': 's2', 'exerciseId': TR, 'kind': 'work', 'sets': 3, 'repsLow': 8, 'repsHigh': 10,
            'targetFlames': 7, 'restSeconds': 120}
    r = k.remplacants(INFOS, {'exerciseId': TR, 'item': item, 'role': 'accessory', 'niveau': 2,
                              'raison': {'code': 'trop_dur'}, 'par_etiquette': 40, 'limite': 200})
    dep = {x['exerciseId']: x['depart'] for x in r['remplacants']}
    neg = [e for e in dep if rp.excentrique(e)]
    assert neg
    for e in neg:
        assert dep[e]['repsHigh'] is not None and dep[e]['repsHigh'] <= 5, (e, dep[e])
    servi = rp.item_remplace(k, dict(item, exerciseId='sw-traction-negative',
                                     remplace={'exerciseId': TR, 'raison': 'trop_dur'}))
    assert (servi['repsLow'], servi['repsHigh']) == (4, 5)
    # Négatif écrit remplacé par un autre négatif : plage écrite gardée.
    ecrit = dict(item, exerciseId='sw-traction-negative', repsLow=6, repsHigh=8)
    servi = rp.item_remplace(k, dict(ecrit, exerciseId='cd-traction-archer-excentrique-lente',
                                     remplace={'exerciseId': 'sw-traction-negative', 'raison': 'trop_dur'}))
    assert (servi['repsLow'], servi['repsHigh']) == (6, 8)
    # Négatif lesté supramaximal sans historique : défaut 6-8 borné.
    assert rp.borne_excentrique(DL, 'sl-dips-negatif-leste-supramaximal', 6, 8, False) == (4, 5)
    assert rp.borne_excentrique(DL, 'sl-dips-negatif-leste-supramaximal', 6, 8, True) == (6, 8)
    assert rp.borne_excentrique(DL, 'sw-dips-negatifs', 3, 5, False) == (3, 5)
    # Bas déjà sous 4 : gardé.
    assert rp.borne_excentrique(TR, 'sw-traction-negative', 3, 8, False) == (3, 5)
    assert rp.borne_excentrique(TR, 'sw-traction-negative', None, 9, False) == (4, 5)


def test_regle_excentrique_egale_au_catalogue():
    """La règle de l'identifiant rend les exercices `contractionMode:
    eccentric` du catalogue, sauf le depth drop (réception, pas une descente
    contrôlée), et aucun autre."""
    vus = 0
    for x in INFOS:
        if x['id'] == 'mu-depth-drop':
            continue
        assert rp.excentrique(x['id']) == (x.get('contractionMode') == 'eccentric'), x['id']
        vus += rp.excentrique(x['id'])
    assert vus == 21

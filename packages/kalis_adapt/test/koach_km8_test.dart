// Koach 1.0.10 (lot KM8, DECISIONS_CP.md C17.57) : parité une à une avec la
// référence Python (`reference/tests/test_km8.py`, fixture
// `test/fixtures/km8/km8.json` de `generer_km8.py`) : garde du temps du
// journal (séance versée avant la dernière fin de semaine posée au jour le
// plus avancé, décalage gardé, plan et état du journal réparé), coupure
// longue avec rattrapage et reprise, seuil de 14 jours, fatigue de séance
// lue sur la note fermée (clé vraie, fausse, absente), négatifs a priori.
//
// Données synthétiques seulement (C17.33).
import 'dart:convert';
import 'dart:io';

import 'package:kalis_adapt/koach.dart';
import 'package:test/test.dart';

import 'koach_parite_test.dart' show comparer, lireFixture;

final Json _params =
    jsonDecode(File(koachFichierParametres).readAsStringSync()) as Json;

final Map<String, Json> _fiches = lireFichesKoach(
  File(koachFichierFiches).readAsStringSync(),
);

final List<Json> _infos = [
  for (final x in jl(
    jm(
      jsonDecode(
        utf8.decode(
          gzip.decode(
            File('reference/donnees/catalogue_infos.json.gz').readAsBytesSync(),
          ),
        ),
      ),
    )['exercises'],
  ))
    jm(x),
];

Json _paramsDe(Json scenario) {
  final p = copieJson(_params);
  final me = jm(p['mesure']);
  final mesure = jmOu(scenario['mesure']) ?? <String, Object?>{};
  for (final k in mesure.keys) {
    if (mesure[k] == null) {
      me.remove(k);
    } else {
      me[k] = mesure[k];
    }
  }
  return p;
}

/// Rejoue un scénario de la fixture : (moteur, sorties des plans de séance).
(Koach, List<Json>) _rejouerScenario(Json s, List<String> ecarts) {
  final k = Koach(_paramsDe(s), _fiches, copieJson(jm(s['profil'])));
  final plans = <Json>[];
  var i = 0;
  for (final et0 in jl(s['etapes'])) {
    final et = jm(et0);
    final op = et['op'];
    if (op == 'observe') {
      k.observe(copieJson(jm(et['e'])));
    } else if (op == 'plan') {
      final c = jm(et['c']);
      final r = k.plan(copieJson(c));
      if (et.containsKey('sortie')) {
        comparer(r, et['sortie'], 'etape[$i].plan', ecarts);
        comparer(k.explain(), et['raisons'], 'etape[$i].raisons', ecarts);
        if (c['horizon'] == 'seance') {
          plans.add(jsonDecode(jsonEncode(r)) as Json);
        }
      }
    } else if (op == 'remplacants') {
      final r = k.remplacants(_infos, copieJson(jm(et['demande'])));
      comparer(r, et['sortie'], 'etape[$i].remplacants', ecarts);
    } else if (op == 'posterior') {
      comparer(k.posterior(), et['sortie'], 'etape[$i].posterior', ecarts);
    }
    i++;
  }
  return (k, plans);
}

Json _scenario(Json fx, String nom) =>
    jm(jl(fx['scenarios']).firstWhere((x) => jm(x)['nom'] == nom));

Json _sansHorloge(Json post) {
  final p = jsonDecode(jsonEncode(post)) as Json;
  p.remove('horloge');
  return p;
}

void main() {
  final fx = lireFixture('test/fixtures/km8/km8.json');

  group('KM8 : parité avec la référence (test/fixtures/km8/km8.json)', () {
    test('version des paramètres', () {
      expect(fx['version'], koachParametresVersion);
      expect(_params['version'], '1.0.10-ref.1');
      expect(jm(_params['mesure'])['fatigue_intra_selon_note'], isTrue);
    });
    for (final sc in jl(fx['scenarios'])) {
      final s = jm(sc);
      test('${s['nom']}', () {
        final ecarts = <String>[];
        final (k, _) = _rejouerScenario(s, ecarts);
        expect(ecarts, isEmpty, reason: ecarts.join('\n'));
        // Le journal se rejoue à l'identique (décalage recalculé).
        final k2 = rejouer(
          _paramsDe(s),
          _fiches,
          copieJson(jm(s['profil'])),
          k.journal,
        );
        final e2 = <String>[];
        comparer(
          k2.posterior(),
          jsonDecode(jsonEncode(k.posterior())),
          'rejeu',
          e2,
        );
        expect(e2, isEmpty, reason: e2.join('\n'));
      });
    }
  });

  group('KM8 : garde du temps du journal', () {
    test('reprise dans le passé = journal réparé', () {
      final (k1, p1) = _rejouerScenario(_scenario(fx, 'recul_reprise'), []);
      final (k2, p2) = _rejouerScenario(_scenario(fx, 'journal_repare'), []);
      expect(k1.horloge, {
        'decalage': 27,
        'reculs': 1,
        'dernier_recul': 27,
        'hors_ordre': 0,
      });
      expect(k2.horloge, {
        'decalage': 0,
        'reculs': 0,
        'dernier_recul': 0,
        'hors_ordre': 0,
      });
      expect(k1.jour, 143);
      expect(jsonEncode(p1), jsonEncode(p2));
      expect([for (final x in jl(p1.first['items'])) jm(x)['sets']], [3, 2]);
      expect(
        jsonEncode(_sansHorloge(k1.posterior())),
        jsonEncode(_sansHorloge(k2.posterior())),
      );
    });

    test('reculs successifs cumulés', () {
      final (k, _) = _rejouerScenario(_scenario(fx, 'reculs_successifs'), []);
      expect(k.horloge, {
        'decalage': 27,
        'reculs': 2,
        'dernier_recul': 16,
        'hors_ordre': 0,
      });
      expect(jm(k.posterior()['horloge'])['reculs'], 2);
      expect(k.jour, 63);
    });

    test('séance saisie hors ordre : lecture de 1.0.9, sans décalage', () {
      final (k, plans) = _rejouerScenario(_scenario(fx, 'hors_ordre'), []);
      expect(k.horloge, {
        'decalage': 0,
        'reculs': 0,
        'dernier_recul': 0,
        'hors_ordre': 1,
      });
      expect(k.jour, 110);
      expect(k.modele.jour, 110);
      expect(k.seances.joursSeances, [...k.seances.joursSeances]..sort());
      final raisons = [
        for (final x in jl(plans.last['raisons'] ?? <Object?>[])) jm(x)['code'],
      ];
      expect(raisons, isNot(contains('koach.reprise_coupure')));
    });

    test('fin de semaine en retard : pas de recul', () {
      final k = Koach(copieJson(_params), _fiches, <String, Object?>{
        'niveau': 2,
        'sexe': 'male',
        'poids_kg': 75.0,
        'declares': <String, Object?>{},
        'zones_fragiles': <Object?>[],
      });
      k.observe({
        'type': 'seance_debut',
        'jour': 20,
        'bilan': null,
        'contexte': {'semaine': 2},
      });
      k.observe({'type': 'semaine_fin', 'jour': 14, 'semaine': 1});
      expect(k.modele.jour, 20);
      k.observe({
        'type': 'seance_debut',
        'jour': 20,
        'bilan': null,
        'contexte': {'semaine': 2},
      });
      expect(k.horloge['reculs'], 0);
      k.observe({
        'type': 'seance_debut',
        'jour': 19,
        'bilan': null,
        'contexte': {'semaine': 2},
      });
      expect(k.horloge, {
        'decalage': 0,
        'reculs': 0,
        'dernier_recul': 0,
        'hors_ordre': 1,
      });
      expect(k.jour, 19);
    });

    test('même jour que la dernière séance après une fin de semaine', () {
      final k = Koach(copieJson(_params), _fiches, <String, Object?>{
        'niveau': 2,
        'sexe': 'male',
        'poids_kg': 75.0,
        'declares': <String, Object?>{},
        'zones_fragiles': <Object?>[],
      });
      for (final j in [14, 17, 20]) {
        k.observe({
          'type': 'seance_debut',
          'jour': j,
          'bilan': null,
          'contexte': {'semaine': j ~/ 7},
        });
      }
      k.observe({'type': 'semaine_fin', 'jour': 21, 'semaine': 2});
      k.observe({
        'type': 'seance_debut',
        'jour': 20,
        'bilan': null,
        'contexte': {'semaine': 2},
      });
      expect(k.jour, 20);
      expect(k.horloge, {
        'decalage': 0,
        'reculs': 0,
        'dernier_recul': 0,
        'hors_ordre': 0,
      });
      k.observe({
        'type': 'seance_debut',
        'jour': 24,
        'bilan': null,
        'contexte': {'semaine': 3},
      });
      expect(k.jour, 24);
      expect(k.horloge['reculs'], 0);
    });
  });

  group('KM8 : cible de départ des exercices excentriques', () {
    test('règle de l\'identifiant = mode de contraction du catalogue', () {
      for (final i in _infos) {
        final id = i['id'] as String;
        if (id == 'mu-depth-drop') {
          continue;
        }
        expect(
          koachExcentrique(id),
          i['contractionMode'] == 'eccentric',
          reason: id,
        );
      }
    });

    test('dips négatifs : 4 à 5 répétitions', () {
      final r = jm(jl(_scenario(fx, 'negatifs')['etapes']).first)['sortie'];
      final dep = {
        for (final x in jl(jm(r)['remplacants']))
          jm(x)['exerciseId']: jm(jm(x)['depart']),
      };
      expect(dep['sw-dips-negatifs']!['repsLow'], 4);
      expect(dep['sw-dips-negatifs']!['repsHigh'], 5);
    });

    test('même unité : négatif jamais mesuré borné, ligne servie comprise', () {
      final et = jl(_scenario(fx, 'negatifs')['etapes']);
      final r2 = jm(jm(et[1])['sortie']);
      for (final x in jl(r2['remplacants'])) {
        final c = jm(x);
        if (koachExcentrique(c['exerciseId'] as String)) {
          expect(dbl(jm(c['depart'])['repsHigh']), lessThanOrEqualTo(5));
        }
      }
      final plan = jm(jm(et.last)['sortie']);
      final neg = jm(jl(plan['items'])[1]);
      expect(neg['exerciseId'], 'sw-traction-negative');
      expect([neg['repsLow'], neg['repsHigh']], [4, 5]);
      expect(
        koachBorneExcentrique(
          'sl-dips-leste',
          'sl-dips-negatif-leste-supramaximal',
          6,
          8,
          false,
        ),
        (4, 5),
      );
      expect(
        koachBorneExcentrique(
          'sw-traction-negative',
          'cd-traction-archer-excentrique-lente',
          6,
          8,
          false,
        ),
        (6, 8),
      );
      expect(
        koachBorneExcentrique(
          'sw-traction-pronation',
          'sw-traction-negative',
          3,
          8,
          false,
        ),
        (3, 5),
      );
      expect(
        koachBorneExcentrique(
          'sw-traction-pronation',
          'sw-traction-negative',
          null,
          9,
          false,
        ),
        (4, 5),
      );
    });
  });
}

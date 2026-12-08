part of 'koach.dart';

// Façade du moteur (référence `koach/moteur.py`, contrat § 3) :
//   observe(evenement), posterior(), plan(contraintes), explain().
// L'état se recalcule depuis le journal (`rejouer`).

/// Module branché sur le moteur (planification, adhérence, surveillance,
/// contrôle dual). Les crochets sont appelés dans l'ordre de
/// [Koach.extensions].
abstract class Extension {
  void finSeance(Koach koach, ResumeSeance? resume, Json e) {}

  void seanceManquee(Koach koach, Json e) {}

  void finSemaine(Koach koach, Json ligne, Json e) {}

  void decision(Koach koach, Json e) {}

  Object? planSemaine(Koach koach, Json c) => null;
}

/// Extension prévenue quand la surveillance lève l'alerte hors modèle.
abstract interface class AvecAlerteHorsModele {
  void surAlerteHorsModele(Koach koach, List<String> causes);
}

/// Extension qui relit ses paramètres après un import (événement
/// `parametres`).
abstract interface class AvecParametres {
  void appliquerParametres(Json params);
}

/// Extension qui fixe l'hypothèse de dose de la semaine (tirage de
/// Thompson du contrôle dual).
abstract interface class AvecHypothese {
  int? hypothesePourLaSemaine(Koach koach, int semaine, int graine);
}

/// Ce que les crochets de séance savent du jour (contexte de la dernière
/// séance ouverte).
class ContexteSeance {
  ContexteSeance({
    this.semaine,
    this.jourIndex,
    this.jour = 0,
    this.genre,
    this.ecrit = const <Json>[],
  });

  /// Semaine globale (`contexte.semaine`).
  final int? semaine;

  /// Indice du jour d'entraînement dans la semaine (`contexte.jour_index`).
  final int? jourIndex;

  /// Jour depuis le début.
  final int jour;

  /// Nature de la semaine (`contexte.genre`).
  final Object? genre;

  /// Items écrits du jour, avant toute modulation (ceux de l'appel de
  /// `plan`).
  final List<Json> ecrit;
}

/// Extension qui module les items écrits du jour avant la prescription
/// (planification, semaine allégée, bras de volume d'un essai). Appelée par
/// la façade, dans l'ordre de [Koach.extensions] (KM2, constat M6).
abstract interface class AvecItemsDuJour {
  List<Json> itemsDuJour(Koach koach, ContexteSeance ctx, List<Json> items);
}

/// Extension qui retouche la cible d'une série (bras d'intensité d'un
/// essai), sous les bornes de la séance.
abstract interface class AvecCibleSerie {
  Json? cibleSerie(Koach koach, Json item, int index, Json? cible);
}

/// 1.0.9 (KM7) : réponses de forme du jour du bilan (lues par l'a priori de
/// l'effet du jour et par le palier du bilan) ; le reste (douleurs, temps
/// disponible, drapeau) sont des faits.
const List<String> koachClesForme = <String>[
  'overall',
  'sleepHours',
  'sleepQuality',
  'energy',
  'mood',
  'soreness',
  'stress',
  'motivation',
  'nutrition',
  'hydration',
];

/// Vrai sauf pour un bilan qui porte `applique: false` (1.0.9, KM7) ; un
/// journal sans drapeau garde sa lecture (bilan appliqué).
bool koachBilanApplique(Object? bilan) =>
    !(bilan is Map<String, Object?> && bilan['applique'] == false);

/// Le bilan sans sa forme du jour (ni le drapeau) : ce qui sert le plan
/// quand la forme est versée sans être appliquée (1.0.9, KM7).
Json? koachFaitsDuBilan(Json? bilan) {
  if (bilan == null) {
    return null;
  }
  return <String, Object?>{
    for (final e in bilan.entries)
      if (!koachClesForme.contains(e.key) && e.key != 'applique')
        e.key: e.value,
  };
}

/// Le moteur Koach : estimation, prescription, garde-fous.
class Koach {
  Koach(this.params, this.fiches, this.profil)
    : modele = Modele(params, fiches, profil) {
    garde = Gardefous(params, modele.niveau, profil['zones_fragiles']);
    seances = Seances(params, modele, garde, fiches);
  }

  Json params;
  final Map<String, Json> fiches;
  final Json profil;
  final Modele modele;
  late final Gardefous garde;
  late final Seances seances;
  final List<Json> journal = [];
  List<Json> raisons = [];
  int jour = 0;
  final List<Extension> extensions = [];

  /// 1.0.10 (KM8) : garde du temps du journal. Jour interne = jour versé +
  /// `decalage`. Une séance versée après la dernière séance mais avant une
  /// fin de semaine déjà vue (fins de semaine versées en avance, cadre du
  /// journal décalé) est posée au jour le plus avancé ; le décalage garde
  /// ensuite les écarts du journal (`reculs`, `dernier_recul`). Une séance
  /// antérieure à la dernière séance (saisie hors ordre) est lue comme en
  /// 1.0.9, sans décalage (`hors_ordre`). Dit par `posterior()['horloge']`.
  /// Journal monotone : rien ne change.
  final Map<String, int> horloge = {
    'decalage': 0,
    'reculs': 0,
    'dernier_recul': 0,
    'hors_ordre': 0,
  };

  /// Jour interne le plus avancé déjà vu (séance ou fin de semaine).
  int? jourMax;

  /// Jour interne de la dernière séance versée dans l'ordre.
  int? jourSeance;

  /// Contexte de la dernière séance ouverte (crochets de la façade).
  ContexteSeance contexteSeance = ContexteSeance();

  /// Grilles de charge de la dernière séance prescrite (bras d'intensité).
  Map<String, Grille> grillesSeance = {};

  /// Charges externes visées par exercice (événements `reference` et
  /// `cibles`) : posées en `koachCible` sur les items de test (tentatives).
  Map<String, Object?> ciblesTentatives = {};

  /// Charge externe de la première série servie, par exercice (forme des
  /// propositions de l'adhérence).
  final Map<String, double> _derniereCharge = {};

  /// 1.0.9 (KM7) : remplaçants classés et étiquetés d'une ligne servie
  /// ([koachRemplacants]), avec les cibles de départ de Koach. Lecture
  /// seule : rien n'est versé au journal.
  Json remplacants(List<Json> infos, Json demande) =>
      koachRemplacants(infos, demande, this);

  /// Verse un événement du journal (§ 2.1).
  void observe(Json e) {
    journal.add(e);
    try {
      _observe(e);
    } catch (_) {
      // Un événement qui échoue n'entre pas au journal : le journal reste
      // rejouable (l'appelant reconstruit le moteur par `rejouer`, KM2).
      journal.removeLast();
      rethrow;
    }
  }

  void _observe(Json e) {
    final typ = e['type'];
    final m = modele;
    if (typ == 'seance_debut') {
      jour = _jourMonotone(ent(e['jour']), true);
      garde.avancer(jour);
      final bilan = jmOu(e['bilan']);
      if (bilan != null && bilan['pains'] != null) {
        garde.noterSeance(jour, jl(bilan['pains']), posee: true);
      }
      // 1.0.9 (KM7) : bilan versé sans être appliqué (`applique` faux) :
      // plan servi comme avec ses seuls faits (douleurs, temps disponible),
      // forme du jour versée au modèle à la première série.
      final applique = koachBilanApplique(bilan);
      m.debutSeance(jour, bilan, e['poids_kg'], differe: !applique);
      final ctx = dictOuVide(e['contexte']);
      seances.ouvrir(jour, applique ? bilan : koachFaitsDuBilan(bilan), ctx);
      contexteSeance = ContexteSeance(
        semaine: ctx['semaine'] == null ? null : ent(ctx['semaine']),
        jourIndex: ctx['jour_index'] == null ? null : ent(ctx['jour_index']),
        jour: jour,
        genre: ctx['genre'],
      );
    } else if (typ == 'serie') {
      m.observerSerie(jm(e['serie']));
      seances.serieFaite(jm(e['serie']));
    } else if (typ == 'seance_fin') {
      final douleurs = e['douleurs'];
      if (vrai(douleurs)) {
        garde.noterSeance(jour, jl(douleurs), posee: false);
      }
      seances.fermer(dictOuVide(e['seance']));
      final resume = m.finSeance();
      for (final x in extensions) {
        x.finSeance(this, resume, e);
      }
    } else if (typ == 'seance_manquee') {
      for (final x in extensions) {
        x.seanceManquee(this, e);
      }
    } else if (typ == 'semaine_fin') {
      m.avancer(_jourMonotone(ent(e['jour']), false));
      final ligne = m.finSemaine();
      for (final x in extensions) {
        x.finSemaine(this, ligne, e);
      }
    } else if (typ == 'cran') {
      m.changerCran(e['exerciseId'] as String, dbl(e['facteur']));
    } else if (typ == 'poids') {
      if (e['poids_kg'] != null && dbl(e['poids_kg']) > 0) {
        m.poidsKg = dbl(e['poids_kg']);
      }
    } else if (typ == 'decision') {
      for (final x in extensions) {
        x.decision(this, e);
      }
    } else if (typ == 'charge_manuelle') {
      m.observerChargeManuelle(
        e['exerciseId'] as String,
        e['loadKg'],
        e['reps'],
        e['rir'],
      );
    } else if (typ == 'parametres') {
      appliquerParametres(this, jm(e['fichier']));
    } else if (typ == 'plan') {
      _plan(jm(e['contraintes']));
    } else if (typ == 'reference') {
      // Plan de référence de la planification (KM2, constat M7) : versé au
      // journal, le rejeu reconstruit la planification.
      ciblesTentatives = Map<String, Object?>.of(
        dictOuVide(e['cibles_tentatives']),
      );
      for (final x in extensions) {
        if (x is Planification) {
          x.surReference(this, e);
        }
      }
    } else if (typ == 'cibles') {
      ciblesTentatives = Map<String, Object?>.of(
        dictOuVide(e['cibles_tentatives']),
      );
      for (final x in extensions) {
        if (x is Planification) {
          x.surCibles(e);
        }
      }
    }
  }

  /// Jour interne d'un événement daté (1.0.10, KM8) : [jourVerse] +
  /// décalage. Une séance ([seance] vrai) postérieure ou égale à la dernière
  /// séance mais antérieure au jour le plus avancé déjà vu (une fin de
  /// semaine versée en avance) est posée à ce jour (recul compté, décalage
  /// accru d'autant) : le modèle ne reste pas figé et la règle de coupure
  /// voit l'écart réel depuis la dernière séance. Une séance antérieure à la
  /// dernière séance (saisie hors ordre) garde son jour, sans décalage
  /// nouveau (lecture de 1.0.9, comptée). Une fin de semaine en retard ne
  /// recule jamais l'horloge (`Modele.avancer` l'ignore).
  int _jourMonotone(int jourVerse, bool seance) {
    var j = jourVerse + horloge['decalage']!;
    final js = jourSeance;
    if (seance && js != null && j < js) {
      horloge['hors_ordre'] = horloge['hors_ordre']! + 1;
      return j;
    }
    final max0 = jourMax;
    // Même jour que la dernière séance (séance recommencée) : jour gardé.
    if (seance && max0 != null && j < max0 && (js == null || j > js)) {
      final recul = max0 - j;
      horloge['decalage'] = horloge['decalage']! + recul;
      horloge['reculs'] = horloge['reculs']! + 1;
      horloge['dernier_recul'] = recul;
      j = max0;
    }
    if (seance) {
      jourSeance = j;
    }
    if (jourMax == null || j > jourMax!) {
      jourMax = j;
    }
    return j;
  }

  /// L'a posteriori lisible (§ 3.4).
  Json posterior() {
    final m = modele;
    final exercices = <String, Object?>{};
    for (final exId in m.ordre) {
      final t = m.pistes[exId]!;
      final (mu, sd) = m.capacite(exId)!;
      final iv = m.intervalle(exId)!;
      exercices[exId] = <String, Object?>{
        'type': t.type,
        'ln_capacite': mu,
        'ecart_type': sd,
        'valeur': m.valeur(exId),
        'intervalle_90': [iv.$1, iv.$2, iv.$3],
        'seances': t.seances,
        'mesures': t.mesures,
      };
    }
    double sdDe(int i) {
      final v = m.pget(i, i);
      return math.sqrt(v > 0.0 ? v : 0.0);
    }

    return <String, Object?>{
      'jour': m.jour,
      'horloge': Map<String, Object?>.of(horloge),
      'qualites': [for (var q = 0; q < nq; q++) m.m[th + q]],
      'qualites_sd': [for (var q = 0; q < nq; q++) sdDe(th + q)],
      'reponse': m.m[rho],
      'reponse_sd': sdDe(rho),
      'reponse_classes': [for (var c = 0; c < 5; c++) m.m[eps + c]],
      'fatigue_sensibilite': <String, Object?>{
        'nerveux_systemique': m.m[kn],
        'nerveux_local': m.m[kl],
        'musculaire_systemique': m.m[kg],
        'musculaire_local': m.m[km],
      },
      'fatigue': <String, Object?>{
        'nerveux': <String, Object?>{
          'systemique': m.fG[0],
          'local': List<double>.of(m.fL[0]),
        },
        'musculaire': <String, Object?>{
          'systemique': m.fG[1],
          'local': List<double>.of(m.fL[1]),
        },
        'tendineux': Map<String, Object?>.of(m.fTendon),
        'tau': List<double>.of(m.tau),
      },
      'biais_rir': [m.m[ba], m.m[bp]],
      'bruit_rir': m.bruitRir,
      'courbe': [m.m[lam], m.m[ku]],
      'fatigue_intra': m.m[fi],
      'part_tenue': m.m[hh],
      'note_paresseuse': m.paresse[0] / (m.paresse[0] + m.paresse[1]),
      'fiabilite': m.fiabilite.resume(),
      'hypotheses_reponse': List<double>.of(m.poidsHyp),
      'exercices': exercices,
    };
  }

  /// La séance, la série suivante ou la semaine (§ 3.3). L'appel est versé
  /// au journal (événement `plan`).
  Object? plan(Json c) {
    final cc = canonique(c);
    journal.add(<String, Object?>{'type': 'plan', 'contraintes': cc});
    try {
      return _plan(cc);
    } catch (_) {
      journal.removeLast();
      rethrow;
    }
  }

  /// Forme journalisable (JSON) des contraintes.
  static Json canonique(Json c0) {
    final c = Map<String, Object?>.of(c0);
    if (c['horizon'] == 'seance') {
      final ids = <String>[];
      for (final it in listeOuVide(c['items'])) {
        final ex = jm(it)['exerciseId'] as String;
        if (!ids.contains(ex)) {
          ids.add(ex);
        }
      }
      final grilles = <String, Object?>{};
      final zones = <String, Object?>{};
      final gIn = dictOuVide(c['grilles']);
      final zIn = dictOuVide(c['zones']);
      for (final ex in ids) {
        final g = gIn[ex];
        if (g != null) {
          if (g is Grille) {
            grilles[ex] = <String, Object?>{
              'pas': g.pas,
              'minimum': g.minimum,
              'halteres': vrai(g.halteres),
            };
          } else {
            grilles[ex] = Map<String, Object?>.of(jm(g));
          }
        }
        final z = zIn[ex];
        if (z != null) {
          final Json niveaux;
          final Iterable<Object?> provoquees;
          if (z is (Json, Set<String>)) {
            niveaux = z.$1;
            provoquees = z.$2;
          } else {
            final zl = jl(z);
            niveaux = jm(zl[0]);
            provoquees = zl[1] as Iterable<Object?>;
          }
          final tri = [for (final x in provoquees) x as String]..sort();
          zones[ex] = <Object?>[Map<String, Object?>.of(niveaux), tri];
        }
      }
      final slots = [
        for (final it in listeOuVide(c['items'])) jm(it)['slotId'],
      ];
      final roles = <String, Object?>{
        for (final e in dictOuVide(c['roles']).entries)
          if (slots.contains(e.key)) e.key: e.value,
      };
      c['grilles'] = grilles;
      c['zones'] = zones;
      c['roles'] = roles;
    }
    return copieJson(c);
  }

  Object? _plan(Json c) {
    final h = c['horizon'];
    if (h == 'seance') {
      final grilles = <String, Grille>{
        for (final e in dictOuVide(c['grilles']).entries)
          e.key: Grille(
            dbl(jm(e.value)['pas']),
            dbl(jm(e.value)['minimum']),
            vrai(jm(e.value)['halteres']),
          ),
      };
      final zones = <String, (Json, Set<String>)>{
        for (final e in dictOuVide(c['zones']).entries)
          e.key: (
            Map<String, Object?>.of(jm(jl(e.value)[0])),
            {for (final z in jl(jl(e.value)[1])) z as String},
          ),
      };
      final ecrit = [for (final it in jl(c['items'])) jm(it)];
      final ctx = ContexteSeance(
        semaine: contexteSeance.semaine,
        jourIndex: contexteSeance.jourIndex,
        jour: contexteSeance.jour,
        genre: contexteSeance.genre,
        ecrit: ecrit,
      );
      var modules = ecrit;
      for (final Object x in extensions) {
        if (x is AvecItemsDuJour) {
          modules = x.itemsDuJour(this, ctx, modules);
        }
      }
      if (ciblesTentatives.isNotEmpty) {
        modules = [
          for (final it in modules)
            if (ciblesTentatives.containsKey(it['exerciseId']) &&
                it['kind'] == 'test')
              (Map<String, Object?>.of(it)
                ..['koachCible'] = ciblesTentatives[it['exerciseId']])
            else
              it,
        ];
      }
      grillesSeance = grilles;
      final remplacement = modules.any((it) => vrai(it['remplace']));
      if (remplacement) {
        // 1.0.9 (KM7) : ligne remplacée pour aujourd'hui (C17.51.5), servie
        // avec le remplaçant à son emplacement et ses propres cibles ; ses
        // séries sont versées sous l'exercice réel.
        modules = [
          for (final it in modules)
            vrai(it['remplace'])
                ? koachItemRemplace(
                    this,
                    it,
                    grilles[it['exerciseId'] as String],
                  )
                : it,
        ];
      }
      final items = seances.prescrire(
        modules,
        grilles,
        zones,
        dictOuVide(c['roles']),
      );
      if (remplacement) {
        for (final it in modules) {
          final rem = it['remplace'];
          if (vrai(rem)) {
            seances.raisons.add(<String, Object?>{
              'code': 'koach.remplacement',
              'params': <String, Object?>{
                'exercice': it['exerciseId'],
                'de': jm(rem)['exerciseId'],
                'cause': jm(rem)['raison'],
              },
            });
          }
        }
      }
      raisons = List<Json>.of(seances.raisons);
      if (c['groups'] != null) {
        // 1.0.8 (KM6, X2) : groupes de la séance recalés sur le servi.
        return <String, Object?>{
          'items': items,
          'raisons': raisons,
          'groups': groupesServis(c['groups'], c['items'], items),
        };
      }
      return <String, Object?>{'items': items, 'raisons': raisons};
    }
    if (h == 'serie') {
      final item = jm(c['item']);
      final index = ent(c['index']);
      var cible = seances.cible(item, index, listeOuVide(c['faites']));
      raisons = List<Json>.of(seances.raisons);
      for (final Object x in extensions) {
        if (x is AvecCibleSerie) {
          cible = x.cibleSerie(this, item, index, cible);
        }
      }
      return _proposition(item, index, cible);
    }
    if (h == 'semaine') {
      Object? out;
      for (final x in extensions) {
        final r = x.planSemaine(this, c);
        if (r != null) {
          out = r;
        }
      }
      return out;
    }
    throw ArgumentError('horizon inconnu : $h');
  }

  /// Forme d'adhérence (KM2, constat M6) : quand la charge de la première
  /// série d'un exercice chargé change, la cible porte `proposition`
  /// (paliers et moment choisis par [Adherence.forme]) ; la charge servie
  /// ne change pas (garde-fou anti-complaisance : la forme agit sur la
  /// présentation, jamais sur la cible).
  Json? _proposition(Json item, int index, Json? cible) {
    if (cible == null || index != 0 || cible['loadKg'] == null) {
      return cible;
    }
    // Seules les séries de travail entrent dans la mémoire (comme le banc :
    // ni test, ni rampe, ni repère, ni échauffement, ni tentative).
    final kind = item['kind'] ?? 'work';
    if (kind != 'work' ||
        cible['role'] != null ||
        vrai(cible['repere']) ||
        item['koach'] == 'vrai_test') {
      return cible;
    }
    final exId = item['exerciseId'] as String;
    final cle = '$exId|${item['slotId']}';
    final charge = dbl(cible['loadKg']);
    final avant = _derniereCharge[cle];
    _derniereCharge[cle] = charge;
    if (avant == null || (charge - avant).abs() < 1e-9) {
      return cible;
    }
    Adherence? ad;
    for (final Object x in extensions) {
      if (x is Adherence) {
        ad = x;
      }
    }
    if (ad == null) {
      return cible;
    }
    // Une baisse imposée par la sécurité (douleur, reprise, poignet, bilan
    // bas, zone fragile) n'est jamais une suggestion refusable (cahier,
    // Contraintes : la sécurité n'est jamais assouplie).
    if (charge < avant &&
        (garde.actives().isNotEmpty ||
            seances.palier > 0 ||
            _raisonSecurite(raisons, exId))) {
      return cible;
    }
    final g = grillesSeance[exId];
    final pas = (g != null && g.pas > 0) ? g.pas : 2.5;
    final typ = charge > avant ? 'charge_plus' : 'charge_moins';
    final forme = ad.forme(charge, avant, pas, typ, <String, Object?>{
      'bilan_bas': seances.palier > 0,
      'semaine_allegement': contexteSeance.genre == 'deload',
      // Jours des refus : jours versés des événements `decision` (1.0.10 :
      // jour interne moins le décalage de la garde du temps).
      'refus_recents': ad.refusRecents(jour - horloge['decalage']!),
    });
    final out = Map<String, Object?>.of(cible);
    out['proposition'] = <String, Object?>{
      'type': typ,
      'depart': avant,
      'cible': charge,
      'pas': pas,
      'ampleur': (charge - avant).abs() / pas,
      ...forme,
    };
    return out;
  }

  static bool _raisonSecurite(List<Json> rs, String exId) {
    for (final r in rs) {
      final code = r['code'];
      final ex = dictOuVide(r['params'])['exercice'];
      if (ex != null && ex != exId) {
        continue;
      }
      if (code is String &&
          (code.startsWith('koach.douleur') ||
              code.startsWith('koach.reprise') ||
              code.startsWith('koach.poignet') ||
              code == 'koach.zone_fragile' ||
              code == 'koach.retour_gradue' ||
              code == 'koach.surmenage')) {
        return true;
      }
    }
    return false;
  }

  /// Charge de la dernière série de travail servie (première série) d'un
  /// emplacement, mémoire de la forme d'adhérence (lecture, tests de rejeu).
  Map<String, double> get dernieresCharges =>
      Map<String, double>.of(_derniereCharge);

  /// Les raisons des dernières décisions (§ 3.5).
  List<Json> explain() => List<Json>.of(raisons);
}

/// Recalcule l'état depuis le journal.
Koach rejouer(
  Json params,
  Map<String, Json> fiches,
  Json profil,
  List<Json> journal, [
  List<Extension Function()> extensions = const [],
]) {
  final k = Koach(params, fiches, profil);
  for (final f in extensions) {
    k.extensions.add(f());
  }
  for (final e in journal) {
    k.observe(e);
  }
  return k;
}

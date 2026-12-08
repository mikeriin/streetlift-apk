# Sauvegarde KM8 — Koach 1.0.10 (`kalis_adapt` 1.0.9)

Lot KM8 (prompt du propriétaire, 08/12/2026) : recalage du moteur sur le journal réel (mesure KJ1,
`pipeline/cp/livraisons/MESURE_2026-12-08.md`), critère 10 jugé sur J2 (temps civil), accélérateur C
de la campagne Python. Base `moteurs` 266f9626 (Koach 1.0.9). Session Claude Code locale (PC du
propriétaire), worktree `~/dev/kt-moteurs` (branche `moteurs`), `~/dev/kt-pipeline` (branche `pipeline`).
Données personnelles : `~/Kalis/donnees/` (sauvegarde), `~/Kalis/travail/` (scripts `km8_mesure.py`,
`km8_diag.py`, sorties `km8/`) ; rien dans le dépôt.

## Fait

- `ETAT_CP.md` : ligne KM8 « en cours depuis 2026-12-08 13:33 UTC » (pipeline cdaa88de).
- § 2 bis accélérateur (commit local 8432baa9, non poussé) : `banc/_kt_num.c`, `banc/acceleration.py`,
  4 lignes de `banc/campagne.py`, `.gitignore`, `tests/test_acceleration.py` (5 verts en local),
  `banc/mesures.py` (`ids` en dict), `kalis_bench/tool/km2c3_comparer.py` (`first_under` strict).
- Diagnostic J2 (agrégats) : cercle « réserve prévue haute -> aucune fatigue de séance » au poids du corps et
  aux longues séries (rang 4+ : 92 % de notes ouvertes prévues contre 42 % observées) ; BP sort de sa borne.
- Référence Python (non commitée, dans l'arbre de travail) :
  1. `modele.py` : `mesure.fatigue_intra_selon_note` (fatigue de séance lue sur la note fermée) ;
  2. `moteur.py` : garde du temps (`Koach.horloge`, `_jour_monotone`, `posterior()['horloge']`) ;
  3. `remplacants.py` : négatifs a priori ≤ 5 répétitions (C17.56.4) ;
  4. params `1.0.10-ref.1` (clé nouvelle, note), `koach/__init__.py`, `tests/test_km5_rampe.py` (version) ;
  5. `tests/test_km8.py` (10 verts).
- J2 local (agrégats) : base 1.0.9 (a) 6,8 % / cov 89,3 % ; (b) 8,0 % / 85,2 %. 1.0.10 (a) 5,3 % / 91,8 % ;
  (b) 5,6 % / 90,2 %. Fiables (a) 9,9 -> 7,3 % ; cov 80,6 -> 87,1 %. Notes poids du corps -6,14 -> -5,2 rép.
- Variantes écartées (J2) : biais/bruit appris des seules séries chargées, projection du biais dans ses
  bornes (pire : 7,1 %), échelle de courbe par exercice 0,30/0,40, pente du bruit des longues séries 0,04.

- Portage Dart fait (dans l'arbre de travail) : `modele.dart`, `moteur.dart`, `remplacants.dart`, asset
  `koach_params_1_0_10.json` (SHA 4430580d…), `parametres.dart`, versions (kalis_adapt 1.0.9), `koach_km8_test.dart`,
  fixtures `km8` (`fixtures/generer_km8.py`) ; parité verte en local (km8, km7, parite, km2c2) ; format, analyse OK.
- Champ de la garde renommé `temps` -> **`horloge`** (collision avec `KoachChrono.temps` du banc, Python et Dart).
- `banc/acceleration.py` : empreinte lue dans une copie neuve de `koach/numerique.py` (test rouge quand
  l'accélérateur était déjà branché dans le processus de pytest, run a part 61).
- Documents : `CHANGEMENTS_1_0_10.md` (brouillon, § A.5 banc à remplir), `CONTRAT_1_0.md` (note du 08/12, en-tête,
  lignes), `SOURCES.md`, `CHANGELOG.md` 1.0.9, `docs/INTEGRATION_KM3.md` § 14 (pour KB7), `docs/PROPRIETAIRE.md`.
- `kalis_bench` : `test/km2_adversaire_test.dart` constante `_evaluationPython` recalculée (Koach 1.0.10 Python).
- Agrégats publiables du critère 10 : `~/Kalis/travail/km8_publier.py` -> `critere10_km8_2026-12-08.json`.

## En cours

- Run CI a = **48076380337** (claude/ci-cp-a, commit b20016a4, lancé 14:00 UTC ; ne pas relancer s'il tourne ou a
  fini) : base (paramètres 1.0.9, code du lot) contre 1.0.10, graines 0-9, Python accéléré ; recul d'horloge =
  saison plantée. Part 61 (pytest) rouge attendu (fixtures et documents pas à jour dans b20016a4).
- Mesure locale des briques 6-7 (scratchpad `km8_rupture.py`, 3 graines, avec et sans la clé) pour juger
  `test_maladie_alerte_et_semaine_allegee` sur des agrégats.

## Reste à faire

1. Lire le run a et la mesure des briques 6-7 ; décider ; finir `CHANGEMENTS_1_0_10.md` ; test maladie.
2. Régénérer les fixtures sur la CI (Python 3.11, libm) et les reprendre dans l'arbre.
3. Campagne complète (scripts prêts : scratchpad `ci_final/`, DEV_PARTS 1-34, 41-46, 61-64, 101-150, 151-158).
4. Relecture indépendante, publication (`moteurs`, `etiquettes/kalis_adapt-v1.0.9`), livraison.

## Décisions prises

- J2 juge (KJ1 § 5). « Couverture meilleure » = plus près de 90 %, ou dans la bande 88-92 %.
- Squat lourd (n = 6) et tests réels (B, aucun test depuis S15) : pas d'ajustement, re-mesure.
- Variantes comparées dans un run de sous-ensemble (graines 0-9) avant la campagne complète.

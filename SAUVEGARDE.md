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
  2. `moteur.py` : garde du temps (`Koach.temps`, `_jour_monotone`, `posterior()['temps']`) ;
  3. `remplacants.py` : négatifs a priori ≤ 5 répétitions (C17.56.4) ;
  4. params `1.0.10-ref.1` (clé nouvelle, note), `koach/__init__.py`, `tests/test_km5_rampe.py` (version) ;
  5. `tests/test_km8.py` (10 verts).
- J2 local (agrégats) : base 1.0.9 (a) 6,8 % / cov 89,3 % ; (b) 8,0 % / 85,2 %. 1.0.10 (a) 5,3 % / 91,8 % ;
  (b) 5,6 % / 90,2 %. Fiables (a) 9,9 -> 7,3 % ; cov 80,6 -> 87,1 %. Notes poids du corps -6,14 -> -5,2 rép.
- Variantes écartées (J2) : biais/bruit appris des seules séries chargées, projection du biais dans ses
  bornes (pire : 7,1 %), échelle de courbe par exercice 0,30/0,40, pente du bruit des longues séries 0,04.

## En cours

- Run CI a = **48076380337** (claude/ci-cp-a, commit b20016a4, lancé 14:00 UTC ; ne pas relancer s'il tourne ou a fini) : base (paramètres 1.0.9, code du lot) contre 1.0.10, graines 0-9, Python
  accéléré ; recul d'horloge = saison plantée. Fichiers DEV dans le scratchpad `ci/`, pose par `ci_arbre.sh`.
- À surveiller : `test_briques_6_7_banc.py::test_maladie_alerte_et_semaine_allegee` rouge en 1.0.10 (fausse
  alerte au jour 31, maladie non revue) : juger sur les alertes de la campagne avant de décider.

## Reste à faire

1. Lire le run a ; décider ; `CHANGEMENTS_1_0_10.md`, SOURCES/README ; corriger ou justifier le test maladie.
2. Portage Dart, parité 1e-9, fixtures (générées sur la CI : libm), asset `koach_params_1_0_10.json`.
3. Campagne complète CI, parts Python avec `KT_BANC_C=1 PYTHONHASHSEED=0` ; heures-job avant/après.
4. Relecture indépendante, publication (`moteurs`, `etiquettes/kalis_adapt-v1.0.9`), livraison.

## Décisions prises

- J2 juge (KJ1 § 5). « Couverture meilleure » = plus près de 90 %, ou dans la bande 88-92 %.
- Squat lourd (n = 6) et tests réels (B, aucun test depuis S15) : pas d'ajustement, re-mesure.
- Variantes comparées dans un run de sous-ensemble (graines 0-9) avant la campagne complète.

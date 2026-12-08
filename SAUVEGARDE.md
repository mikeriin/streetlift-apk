# Sauvegarde KM8 — Koach 1.0.10 (`kalis_adapt` 1.0.9)

Lot KM8 (prompt du propriétaire, 08/12/2026) : recalage du moteur sur le journal réel (mesure KJ1,
`pipeline/cp/livraisons/MESURE_2026-12-08.md`), critère 10 jugé sur J2 (temps civil), accélérateur C
de la campagne Python. Base `moteurs` 266f9626 (Koach 1.0.9). Session Claude Code locale (PC du
propriétaire), worktree `~/dev/kt-moteurs` (branche `moteurs`), `~/dev/kt-pipeline` (branche `pipeline`).

## Fait

- `ETAT_CP.md` : ligne KM8 « en cours depuis 2026-12-08 13:33 UTC » (pipeline cdaa88de).
- § 2 bis accélérateur (commit local 8432baa9) : `banc/_kt_num.c`, `banc/acceleration.py`, 4 lignes de
  `banc/campagne.py`, `.gitignore`, `tests/test_acceleration.py` (5 tests verts en local, 23 s),
  `banc/mesures.py` (`ids` en dict), `kalis_bench/tool/km2c3_comparer.py` (`first_under` strict).
- Outils locaux (scratchpad, non suivis) : en-têtes Python 3.14 extraits des .deb, pytest en wheels.
- Base pytest locale : 330/359 ; les 29 échecs sont tous `test_fixtures` (arrondis au dernier bit de la
  libm locale, glibc récente ; sur la CI seul `numerique.json` est rouge, connu depuis KM4).

## En cours

- Diagnostic des écarts sur les agrégats (J2, fenêtres a et b), garde du temps du journal.

## Reste à faire

1. Corrections de la référence Python, `koach_params_1_0_10.json` (`1.0.10-ref.1`),
   `CHANGEMENTS_1_0_10.md`.
2. Variantes sur un sous-ensemble de graines ; mesure J2 locale (agrégats seulement).
3. Portage Dart, parité 1e-9, fixtures (générées sur la CI : libm).
4. Campagne complète CI (`claude/ci-cp-a`), parts Python avec `KT_BANC_C=1 PYTHONHASHSEED=0`.
5. Relecture indépendante, publication (`moteurs`, `etiquettes/kalis_adapt-v1.0.9`), livraison.

## Décisions prises

- (à compléter)

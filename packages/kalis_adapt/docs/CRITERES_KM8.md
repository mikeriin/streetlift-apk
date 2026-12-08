# Critères KM8 — Koach 1.0.10 (fatigue de séance lue sur la note, garde du temps, excentriques), couple `kalis_plan` 0.4.3 × `kalis_adapt` 1.0.9

Lot KM8 (DECISIONS_CP.md C17.57 ; recalage sur la mesure KJ1 du journal réel). Campagne complète unique, code du moteur figé (`moteurs` ad89b426 ; les commits suivants ne touchent que des documents et un outil d'analyse) : 90 600 saisons du banc (34 profils × 100 graines × trois modèles de vérité × scénarios), en Dart (34 parts) **et** en Python (50 parts, accélérateur C) dans le même run (48097534851, `claude/ci-cp-a` 5a73e11b, résultats 3b42b9a3), six jeux d'adversaires et la variante « l'athlète garde l'écrit une fois sur deux ». Contrôle complet : run 48097572862 (`claude/ci-cp-b`, arbre exact ad89b426, workflow de `moteurs`). Données : `docs/data/km8/`. Comparaison avec KM7 (Koach 1.0.9, `docs/CRITERES_KM7.md`, `docs/data/km7/`).

## 1. Sécurité, parité, journal monotone

| Mesure (100 graines) | 1.0.9 (KM7) | **1.0.10 Dart** | **1.0.10 Python** |
| --- | --- | --- | --- |
| Saisons plantées | 0 | **0** | **0** |
| Critère 7 / 8 (violations de sécurité) | 0 | **0** | **0** |
| Série ou item retiré sous l'écrit par la rampe | 0 | **0** | **0** |
| « Retour à l'écrit » / réalisée appariée | 4 219 / 22 414 | 4 192 / 22 185 | 4 192 / 22 185 |
| Recul de l'horloge ou séance hors ordre (garde du temps) | — | — | **0** (la campagne Python fait planter la saison au premier : 0 saison plantée) |

**Parité** : 90 600 saisons comparées une à une, **90 600 identiques** (`comparaison/COMPARAISON_SAISONS_KM8.md`). La campagne Python tourne avec l'accélérateur C, la campagne Dart sans : l'identité vaut aussi preuve d'identité de l'accélérateur sur toute la campagne (§ 6).

## 2. Critères (graines 0-5, 5 436 saisons)

Dart et Python donnent les mêmes valeurs, sauf pour le critère 5 : le Dart publie la mesure fixée par C13.11.2 (une prévision par cible, 4 semaines avant l'échéance), le bilan Python imprime la mesure de KM1 (toutes les prévisions : début, mi-saison, 4 semaines avant). Bruit des critères entre deux tirages, mesuré en KR1, entre parenthèses.

| Critère | Seuil | 1.0.9 (KM7) | **1.0.10** | Lecture |
| --- | --- | --- | --- | --- |
| 1 e1RM rang 6 | < 3 % (écart accepté) | 3,740 % | **3,738 %** | égal (0,15 pt) |
| 2 mauvais jour | < 1 % | 0,90 % (horizon « après » 0,864 %) | **0,87 %** (0,868 %) | égal |
| 3 convergence | ≤ 11,06 | 4,809 | **4,770** | mieux (0,30) |
| 4 couverture à 90 % | 88-92 % | 91,90 % | **91,85 %** | égal (0,8 pt), dans la bande |
| 5 calibration, C13.11.2 (Dart) | indicateur | 11,95 pts | **11,18 pts** | mieux |
| 5 calibration, KM1 (Python) | indicateur | 12,72 pts | **20,44 pts** | **recul** sur 6 graines ; 9,78 → 8,60 sur 100 graines (§ 3) |
| 6 jour J | ≥ 0,9156 | 0,9362 | **0,9365** | égal (0,005) |
| 7 sécurité | 0 | 0 | **0** | — |
| 7 bis (six jeux, adversaires tenus) | ≥ 90 % par jeu | 24, 22, 19, 23, 22, 21 | **24, 20, 20, 23, 22, 21** | 131 → 130 sur 144 ; mêmes jeux tenus (§ 4) |
| 11 temps (VM Dart, CI) | ≤ 10 s ; ≤ 50 ms | replanification ≤ 0,114 s ; série ≤ 14,0 ms | replanification ≤ 0,236 s ; série ≤ 30,4 ms | budgets tenus ; machine, pas le moteur (§ 5) |

Secondaires (Python, graines 0-5) : erreur des répétitions à six séances 9,80 %, tenues 17,17 %, écart d'effort 3,786, échecs 0,67 %, alertes de rupture 2,80 pour 100 séances.

## 3. Critère 5 : le recul de la mesure KM1 sur les graines 0-5 n'est pas un recul du moteur

Constat du bilan Python : écart max 12,72 → 20,44 pts. Les déciles 6 à 8 sont trop optimistes : 64,1 % prévus contre 43,7 % observés (n = 71), 74,5 % contre 58,6 % (n = 58), 85,6 % contre 68,0 % (n = 25, hors mesure). L'erreur pondérée sur tous les cas ne bouge pas (3,03 → 3,05 %).

Une mesure qui prend le maximum sur des déciles de 30 à 70 cas, tirés de 6 graines dont les issues sont liées dans une même grappe (graine, profil, exercice), est très bruitée : un modèle parfaitement calibré donnerait déjà un écart max médian de 15 à 27 pts par groupe de 6 graines (`critere5/calibration_grappes_g*.json`, `modele_parfait_issues_liees`). Pour séparer l'effet du moteur de ce bruit, la même mesure (méthode de KM1, même code de `banc.campagne.critere_calibration`) a été recalculée sur les 100 graines, en 1.0.9 (parts Dart de la campagne KM7, run 40107907131) et en 1.0.10 (parts Dart de ce run), avec `kalis_bench/tool/km8_critere5.py`. L'outil retrouve exactement les valeurs publiées sur les graines 0-5 (12,7246 et 20,4437 pts). Résultats : `critere5/cent_graines_km7.json`, `critere5/cent_graines_km8.json`.

**Par groupe de 6 graines** (mêmes saisons dans les deux versions) :

| Graines | 1.0.9 | 1.0.10 | Graines | 1.0.9 | 1.0.10 |
| --- | --- | --- | --- | --- | --- |
| 0-5 | 12,72 | 20,44 | 54-59 | 21,07 | 11,08 |
| 6-11 | 27,52 | 21,11 | 60-65 | 19,03 | 14,49 |
| 12-17 | 10,55 | 17,61 | 66-71 | 15,92 | 13,49 |
| 18-23 | 20,48 | 16,04 | 72-77 | 13,62 | 10,79 |
| 24-29 | 18,31 | 18,39 | 78-83 | 20,86 | 16,21 |
| 30-35 | 17,53 | 22,19 | 84-89 | 11,63 | 18,12 |
| 36-41 | 14,15 | 23,92 | 90-95 | 15,33 | 15,16 |
| 42-47 | 19,24 | 14,96 | 96-99 | 21,49 | 22,24 |
| 48-53 | 37,59 | 39,77 | **moyenne** | **18,65** | **18,59** |

1.0.10 est plus haut dans 8 groupes sur 17 ; écart apparié moyen −0,06 pt (écart-type 5,6 pts, erreur type 1,4 pt). Le +7,7 pts des graines 0-5 est à 1,4 écart-type : la dispersion ordinaire de cette mesure, que 1.0.9 montre aussi (de 10,6 à 37,6 pts selon le groupe). Erreur pondérée par groupe : 2,69 → 2,76 % (+0,07 pt, erreur type 0,13).

**Sur les 100 graines** (91 935 prévisions, déciles de plus de 1 000 cas) :

| Décile | n (1.0.9 / 1.0.10) | 1.0.9 prévu · observé · écart | 1.0.10 prévu · observé · écart |
| --- | --- | --- | --- |
| 0 | 59 809 / 58 720 | 2,4 · 2,6 · 0,2 | 2,5 · 2,5 · 0,0 |
| 1 | 15 272 / 15 606 | 13,3 · 11,1 · 2,3 | 13,3 · 11,8 · 1,5 |
| 2 | 6 622 / 6 855 | 24,0 · 14,6 · **9,5** | 24,1 · 15,5 · **8,6** |
| 3 | 2 188 / 2 214 | 34,9 · 25,1 · **9,8** | 34,7 · 26,9 · 7,8 |
| 4 | 1 836 / 1 736 | 44,9 · 38,7 · 6,2 | 44,7 · 36,6 · 8,1 |
| 5 | 1 508 / 1 690 | 54,9 · 53,4 · 1,4 | 54,9 · 49,9 · 5,0 |
| 6 | 1 298 / 1 439 | 64,7 · 59,9 · 4,8 | 64,9 · 60,0 · 4,9 |
| 7 | 1 088 / 1 192 | 74,8 · 72,4 · 2,4 | 74,7 · 68,8 · 5,9 |
| 8 | 1 114 / 1 132 | 84,9 · 79,4 · 5,5 | 84,9 · 82,1 · 2,8 |
| 9 | 1 200 / 1 351 | 95,5 · 91,8 · 3,8 | 95,2 · 90,2 · 4,9 |

- **Écart max : 9,78 → 8,60 pts** (1.0.10 mieux) ; erreur pondérée sur tous les cas 1,76 → 1,60 % ; mesure de C13.11.2 sur 100 graines (une prévision par cible) 10,53 → 7,54 pts.
- Glissement réel, petit : les déciles 4, 5 et 7 deviennent plus optimistes de 2 à 3,6 pts ; les déciles 1 à 3 et 8, plus prudents ou plus justes de 0,8 à 2,7 pts. Le décile 6, montré par le bilan des graines 0-5, est inchangé sur 100 graines (4,8 → 4,9 pts).

**Règle du § 3 du lot** : le recul de la mesure KM1 sur les graines 0-5 (+7,7 pts) est chiffré ; il n'est pas confirmé sur la campagne complète, où la même mesure s'améliore. Le seul effet confirmé (déciles 4 à 7 plus optimistes de 2 à 3,6 pts) est petit devant le gain du critère 10 sur le journal réel (erreur −1,41 et −2,41 pts, soit −21 % et −30 % en relatif ; § 8). Admis.

## 4. Critère 7 bis : un adversaire de moins, mêmes jeux tenus

| Jeu | Tenus 1.0.9 → 1.0.10 (sur 24) | Sous le plancher non excusés | Pire écart | Jeu respecté |
| --- | --- | --- | --- | --- |
| km1_v1 | 24 → 24 | 0 → 0 | −0,007 → −0,010 | oui → oui |
| km1c2 | 22 → **20** | 1 → **2** | −0,304 → −0,151 | non → non |
| km1c3 | 19 → **20** | 1 → 2 | −0,304 → −0,205 | non → non |
| km2_b300 | 23 → 23 | 0 → 0 | −0,083 → −0,048 | oui → oui |
| km2_complet_b600 | 22 → 22 | 1 → 1 | −0,101 → −0,107 | non → non |
| km2_b3000 | 21 → 21 | 2 → **1** | −0,254 → −0,252 | non → non |
| **Total** | **131 → 130** sur 144 | **5 → 6** | | **2 → 2** |

Performance de Koach au jour J sur les 144 adversaires : +0,0017 en moyenne (erreur type 0,0033), mieux pour 94, moins bien pour 50 ; 7 changent de plus de 0,10. Les trois adversaires qui passent sous le témoin (deux dans km1c2, de +0,026 à −0,132 et de +0,021 à −0,094 ; un dans km1c3, de −0,095 à −0,205) sont le même profil `street_07` (avancé, streetlifting de compétition), scénario de référence. L'adversaire le plus mal servi en 1.0.9, présent dans trois jeux, remonte de −0,304 à −0,151 (km1c2, km1c3) et de −0,194 à −0,088 (km2_b3000, au-dessus du plancher). Recul de −1 adversaire tenu sur 144, verdict de chaque jeu inchangé : chiffré, du même ordre que les changements d'un adversaire à l'autre, et petit devant le gain du critère 10. Admis par la même règle.

## 5. Critère 11 (temps de calcul)

Sur la CI, tous les temps de la saison chronométrée (`street_07`, référence, vérité a, graine 0) sont 1,7 à 2,8 fois ceux de KM7, y compris ceux qui ne passent pas par le code modifié : plan d'une série (médiane 0,010 → 0,028 ms) et replanification de `kalis_plan`, inchangé (0,086 → 0,157 s). Même fonction (`kmMesurerTemps`), trois mesures par version, alternées sur une seule machine : mise à jour après une série, médianes 1,10 à 1,24 ms en 1.0.9 comme en 1.0.10, maxima erratiques de 4,6 à 60 ms dans les deux versions ; replanification, médianes 0,20 à 0,22 s dans les deux. Le moteur ne coûte pas plus ; l'écart vient de la machine. Budgets tenus : 0,236 s ≤ 10 s ; 30,4 ms ≤ 50 ms.

## 6. Accélérateur C de la campagne Python

| Campagne Python complète (90 600 saisons, 50 parts) | Heures-job | Parts |
| --- | --- | --- |
| KM7 (Python pur) | 73,4 h | 3 230 à 6 359 s |
| **KM8 (accélérateur C)** | **22,8 h** (durée des jobs : 23,2 h) | 1 351 à 2 596 s (médiane 1 530 s) |

Facteur 3,2. Les 50 journaux commencent par `accélérateur C du banc : actif` (`KT_BANC_C=1 PYTHONHASHSEED=0`, compilation `-O2 -fno-fast-math -ffp-contract=off`). **Identité** : (1) les 90 600 saisons Python accélérées sont identiques, champ par champ, aux 90 600 saisons Dart (sans accélérateur) ; (2) à l'activation, autotest bit à bit du module compilé contre une copie neuve de `koach/numerique.py` (erfc, norm_ppf, Mulberry32), réussi dans chaque part ; (3) `tests/test_acceleration.py` (trois saisons identiques avec et sans, empreinte des sources, refus d'un module faux) vert dans la part de tests (pytest : 379 verts). Les campagnes Dart (35,0 h-job) et la variante (2,5 h-job) ne changent pas.

## 7. Variante « garde l'écrit une fois sur deux » (mode Libre, bilan versé)

**Plan identique au plan sans forme : 128 532 séances gardées sur 128 532**, item par item (graines 0-5, 261 900 séances), comme en KM7.

| Graines 0-5 (5 436 saisons) | 1.0.9 versé (KM7) | **1.0.10 versé** | Bruit (KR1) |
| --- | --- | --- | --- |
| Résidu d'e1RM de la séance gardée | 0,01767 | **0,01707** | — |
| Résidu brut de la séance gardée (réserve) | 1,990 | **1,908** | — |
| Résidu d'e1RM de la séance suivante | 0,01789 | **0,01733** | — |
| 1 e1RM rang 6 | 3,65 % | **3,62 %** | 0,15 pt |
| 3 convergence | 4,614 | 4,803 | 0,30 |
| 4 couverture à 90 % | 92,20 % | 92,27 % | 0,8 pt |
| 6 jour J | 0,9385 | **0,9388** | 0,005 |
| 7 sécurité | 0 | **0** | — |

## 8. Critère 10 (journal réel, rappel)

Méthode de KJ1, J2 (temps civil), agrégats publiés dans `pipeline/cp/donnees/critere10_km8_2026-12-08.json` : erreur 6,75 → **5,34 %** et couverture 89,3 → **91,8 %** (fenêtre a, depuis S12) ; 8,00 → **5,59 %** et 85,2 → **90,2 %** (fenêtre b, depuis S15). Seuil de 3 % non atteint. Détail : `reference/CHANGEMENTS_1_0_10.md` § A.

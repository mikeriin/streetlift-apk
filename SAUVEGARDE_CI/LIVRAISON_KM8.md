# Livraison KM8 — Koach 1.0.10 : recalage du moteur sur le journal réel (`kalis_adapt` 1.0.9)

Lot KM8 du pipeline CP (lot de méthode Koach ; décision C17.57 ; prompt du propriétaire « Prompt 2 — Recalage du moteur de Koach sur mes résultats »), voie A, session Claude Code locale du 08/12/2026 (13:33 UTC → 20:45 UTC, reprise après une fermeture de session pendant la campagne). Prérequis : mesure KJ1 (`livraisons/MESURE_2026-12-08.md`, `donnees/rejeu_journal_agregats_2026-12-08.json`). Données personnelles : règles de KJ1 (sauvegarde dans `~/Kalis/donnees/`, scripts et sorties détaillées dans `~/Kalis/travail/`, rien dans le dépôt) ; seuls des agrégats sont publiés (C17.33) ; tests sur données synthétiques.

**En une phrase** : Koach lisait mal la fatigue que laisse une série dans la séance quand la note est bruitée (longues séries au poids du corps) ; elle se lit désormais sur la note, et sur le journal réel (J2, temps civil) l'erreur à une séance passe de 6,75 % à 5,34 % (fenêtre a) et de 8,00 % à 5,59 % (fenêtre b), la couverture de 89,3 % à 91,8 % et de 85,2 % à 90,2 %. Sur le banc, critères 1 à 6 égaux ou meilleurs qu'en 1.0.9, deux reculs chiffrés et admis par la règle du lot (calibration de KM1 sur 6 graines, non confirmée sur 100 graines ; critère 7 bis, un adversaire tenu de moins sur 144), 0 violation de sécurité sur 90 600 saisons en Python et en Dart, identiques une à une.

## 1. Livré

| Paquet | Version | Étiquette | Contenu |
| --- | --- | --- | --- |
| `kalis_adapt` | **1.0.9** (Koach 1.0.10, `1.0.10-ref.1`) | `etiquettes/kalis_adapt-v1.0.9` | Référence Python : `koach/modele.py` (fatigue de séance lue sur la note), `koach/moteur.py` (garde du temps du journal, `posterior()['horloge']`), `koach/remplacants.py` (excentriques), `params/koach_params_v1.json` (clé nouvelle), `banc/_kt_num.c` et `banc/acceleration.py` (accélérateur C du banc), `tests/test_km8.py` (14 tests), `tests/test_acceleration.py`, `fixtures/generer_km8.py` ; Dart : `modele.dart`, `moteur.dart`, `remplacants.dart`, `parametres.dart`, asset `assets/koach/koach_params_1_0_10.json`, `test/koach_km8_test.dart` ; documents `reference/CHANGEMENTS_1_0_10.md`, `CONTRAT_1_0.md` (note du 08/12), `SOURCES.md`, `CHANGELOG.md`, `docs/INTEGRATION_KM3.md` § 14, `docs/CRITERES_KM8.md`, `docs/data/km8/` ; `kalis_bench/tool/km8_critere5.py` (critère 5 sur 100 graines) |

`kalis_plan` 0.4.3, `kalis_core`, `kalis_bench` 0.5.9 : inchangés (dans `kalis_bench` : une constante de test recalculée, des fixtures régénérées, `tool/km2c3_comparer.py` corrigé (`first_under` strict) et un outil d'analyse ajouté). `moteurs` : **c24ff411** (trois commits sur 266f9626 : 8432baa9 accélérateur, ad89b426 Koach 1.0.10, c24ff411 critères ; le dernier ne touche que des documents, des données et l'outil d'analyse : le code est celui de l'arbre contrôlé ad89b426), poussé en avance rapide ; `etiquettes/kalis_adapt-v1.0.9` = c24ff411.

Contrôles :

- **Campagne complète** : run 48097534851 (`claude/ci-cp-a` 5a73e11b = arbre ad89b426 + scripts du contrôle ; résultats 3b42b9a3), vert : 90 600 saisons en Dart (34 parts) et en Python (50 parts, accélérées), six jeux d'adversaires, variante « garde l'écrit », tests (pytest 379, `kalis_adapt` 443, `kalis_bench` 296, `kalis_plan` 627).
- **Contrôle complet** : run 48097572862 sur `claude/ci-cp-b` 49f8e4ab, arbre exact ad89b426 (workflow `ci-paquets.yml` de `moteurs`), vert.
- Mise au point : run 48076380337 (comparaison des variantes, graines 0-9), runs 48082334430 et 48094001674 (fixtures de parité produites sur la CI, avant et après la relecture).

## 2. Écarts traités (ordre de KJ1)

Ordre de KJ1 (§ 4 de la mesure), du plus coûteux au moins coûteux. Chiffres : J2, agrégats ; « a » = depuis S12, « b » = nouveau programme, depuis S15.

| # | Écart (KJ1) | Traité dans KM8 | Avant → après (1.0.9 → 1.0.10) |
| --- | --- | --- | --- |
| 1 | Temps du journal après une coupure | **Part du moteur** : garde du temps (`horloge`). Une séance qui suit la dernière séance mais précède une fin de semaine versée en avance est posée au jour le plus avancé : le modèle n'est plus figé et la règle de coupure voit l'écart réel. Une saisie hors ordre garde son jour, comme en 1.0.9, et ne crée plus de fausse coupure (jours de séance triés). Coupure longue sur journal monotone (rattrapage, `seance_manquee`, reprise ≥ 14 jours) : vérifiée, rien à corriger (tests). **Part de l'application** (origine du temps, journal monotone, réparation de l'existant) : lot KB7. | Scénario synthétique de la forme de la reprise : 1.0.9 sert la séance de retour entière, mesures et tests permis ; 1.0.10 voit la coupure de 28 jours, réduit les séries, ni série repère ni test, plan et état identiques au journal réparé. J1 (informatif) : 1 recul de 27 jours, 0 hors ordre. Banc : 0 recul, 0 hors ordre sur 90 600 saisons. |
| 2 | Squat de compétition lourd surestimé | Pas de changement propre (n = 6, KJ1 demandait confirmation). Effet indirect de la fatigue lue sur la note. | Principaux : erreur 5,03 → 3,74 % (a), 6,00 → 3,76 % (b) ; biais +3,6 → +1,8 % (a), +4,9 → +1,9 % (b). |
| 3 | Accessoires à 11 répétitions et plus | Fatigue de séance lue sur la note fermée (`mesure.fatigue_intra_selon_note`). | 11 rép. et plus : erreur 8,71 → 6,77 % et couverture 85,2 → 88,5 % (a) ; 10,43 → 7,12 % et 78,6 → 85,7 % (b). |
| 4 | Réserve prévue trop haute au poids du corps | Même changement : la fatigue que laisse une série notée dure ne se perd plus dans le bruit des longues séries. | Écart des notes fermées −6,14 → −5,22 rép. (a), −6,14 → −4,79 (b). Notes ouvertes prévues 79,2 → 81,6 % (a), 77,6 → 80,3 % (b), contre 56,5 et 58,3 % observées : **pas mieux** (limites). |
| 5 | Calibration des notes, exercices chargés | Pas de changement propre ; effet indirect. | Notes ouvertes prévues 32,0 → 25,8 % (a), 31,9 → 21,7 % (b), contre 6,9 et 2,0 % observées ; écart des notes fermées −0,55 → −0,34 rép. (a). Reste trop haut. |
| 6 | Séries perdues entre l'application et Koach | Application : lot KB7. | — |
| 7 | Tests réels (B) | Aucun test depuis S15 : rien à mesurer. | — |
| 8 | Intervalles de l'application avec les extensions | Application ; le moteur seul couvre mieux (ci-dessous). | — |
| — | C17.56.4 : départ a priori des excentriques (et isométriques) | Remplaçant excentrique jamais mesuré borné à 4-5 répétitions (proposition et ligne servie). Isométriques revues : plausibles, inchangées. | Dips négatifs proposés à 24-30 → 4-5 ; traction 8-10 remplacée par une négative → 4-5. |

Variantes écartées (mesurées sur J2, sans gain ou pire) : biais et bruit des notes appris des seules séries chargées (5,7 %), projection du biais proportionnel (7,1 %), écart-type a priori de l'échelle de courbe 0,30 et 0,40 (5,5 %), pente du bruit des longues séries 0,04 (5,4 %), fatigue lue sur la note pour tous les compartiments (5,3 %, portée plus large, non retenue). Détail : `packages/kalis_adapt/reference/CHANGEMENTS_1_0_10.md`.

## 3. Critère 10 (journal réel, J2, agrégats)

Méthode de KJ1 (rejeu walk-forward de la sauvegarde du 08/12, J2 = temps civil), Koach 1.0.9 (référence intacte de KJ1) puis 1.0.10 (code livré), mêmes données. Agrégats publiés : `pipeline/cp/donnees/critere10_km8_2026-12-08.json` (aucune valeur individuelle, aucune date, aucun identifiant de séance). Seuils de KJ1 : erreur < 3 %, couverture 88-92 %, |biais| < 2 %.

| Fenêtre | Koach | n (A) | Erreur moyenne | Médiane | Biais | Couverture 90 % | Séries ≤ 1,5 en réserve (n · erreur · couverture) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| (a) depuis S12 | 1.0.9 | 122 | 6,75 % | 4,06 % | +0,6 % | 89,3 % | 31 · 9,9 % · 80,6 % |
| (a) | **1.0.10** | 122 | **5,34 %** | 3,11 % | −0,5 % | **91,8 %** | 31 · 7,3 % · 87,1 % |
| (b) depuis S15 | 1.0.9 | 61 | 8,00 % | 5,37 % | +3,3 % | 85,2 % | 13 · 9,6 % · 76,9 % |
| (b) | **1.0.10** | 61 | **5,59 %** | 3,63 % | +1,1 % | **90,2 %** | 13 · 5,1 % · 92,3 % |

- **Erreur** : meilleure dans les deux fenêtres (−1,41 et −2,41 pts). Le seuil de 3 % n'est **pas** atteint : le critère 10 reste non tenu sur l'erreur.
- **Couverture** : (b) entre dans la bande (85,2 → 90,2 %). (a) y reste, plus haute (89,3 → 91,8 %, à 1,8 pt du nominal de 90 % au lieu de 0,7 pt), mais les séries fiables passent de 80,6 à 87,1 %. Le biais entre sous 2 % en (b) (+3,3 → +1,1 %).
- **Notes (C)** : écart des notes fermées −1,42 → −1,10 rép. (a), −1,65 → −1,11 (b) ; notes ouvertes prévues 45,4 → 41,6 % (a) contre 21,0 % observées.

## 4. Banc : critère 7 (C17.17.3), critères 1 à 7 bis et 11

Détail : `packages/kalis_adapt/docs/CRITERES_KM8.md`, données `docs/data/km8/`. Graines 0-5 (5 436 saisons), Dart = Python, comparés à Koach 1.0.9 (KM7) ; bruit de KR1 entre parenthèses.

| Critère | 1.0.9 | **1.0.10** | Lecture |
| --- | --- | --- | --- |
| Saisons plantées (100 graines, Dart et Python) | 0 | **0** | — |
| 7 sécurité (100 graines, Dart et Python) | 0 | **0** | **C17.17.3 tenu** |
| Parité Dart ↔ Python (100 graines) | 90 599 / 90 600 | **90 600 / 90 600** | identiques champ par champ |
| 1 e1RM rang 6 | 3,74 % | 3,74 % | égal (0,15 pt) |
| 2 mauvais jour | 0,90 % | 0,87 % | égal |
| 3 convergence | 4,809 | 4,770 | mieux (0,30) |
| 4 couverture à 90 % | 91,90 % | 91,85 % | égal, dans la bande |
| 5 calibration, mesure de C13.11.2 (Dart) | 11,95 pts | 11,18 pts | mieux ; 100 graines : 10,53 → 7,54 |
| 5 calibration, mesure de KM1 (bilan Python) | 12,72 pts | **20,44 pts** | **recul** sur 6 graines ; 100 graines : 9,78 → 8,60 |
| 6 jour J | 0,9362 | 0,9365 | égal (0,005) |
| 7 bis, adversaires tenus (six jeux) | 24, 22, 19, 23, 22, 21 | 24, **20**, 20, 23, 22, 21 | **131 → 130** sur 144 ; mêmes jeux respectés (2) |
| 11 temps (VM Dart, CI) | ≤ 0,114 s ; ≤ 14,0 ms | ≤ 0,236 s ; ≤ 30,4 ms | budgets (10 s ; 50 ms) tenus ; même machine : 1.0.9 = 1.0.10 |
| Variante « garde l'écrit » : plan identique au plan sans forme | 128 532 / 128 532 | **128 532 / 128 532** | garantie de KM7 tenue |

**Règle du § 3 (régression chiffrée, justifiée, payée par le critère 10)** :

- **Critère 5, mesure de KM1** : +7,7 pts sur les graines 0-5, venus des déciles 6 à 8 (64 % prévus contre 44 % observés, n = 71 ; 75 % contre 59 %, n = 58). Cette mesure prend le maximum sur des déciles de 25 à 70 cas aux issues liées : un modèle parfait donnerait déjà 15 à 27 pts par groupe de 6 graines. Recalculée sur les 100 graines, en 1.0.9 (parts Dart de la campagne KM7, artefacts du run 40107907131) et en 1.0.10 avec le même code (`kalis_bench/tool/km8_critere5.py`, qui retrouve les deux valeurs publiées) : par groupe de 6 graines, moyenne 18,65 → 18,59 pts, 1.0.10 plus haut dans 8 groupes sur 17, écart apparié −0,06 pt (écart-type 5,6) ; sur les 100 graines, **9,78 → 8,60 pts**, erreur pondérée 1,76 → 1,60 %. Seul effet confirmé : les déciles 4, 5 et 7 deviennent plus optimistes de 2 à 3,6 pts, les déciles 1 à 3 et 8 plus justes de 0,8 à 2,7 pts.
- **Critère 7 bis** : 131 → 130 adversaires tenus sur 144, 5 → 6 sous le plancher non excusés, verdict de chaque jeu inchangé. La performance de Koach au jour J sur les 144 adversaires gagne +0,0017 en moyenne (mieux pour 94, moins bien pour 50). Les trois adversaires qui passent sous le témoin sont du même profil (`street_07`, streetlifting de compétition) ; l'adversaire le plus mal servi en 1.0.9 remonte de −0,304 à −0,151.
- **Paiement** : critère 10 sur le journal réel, erreur −1,41 et −2,41 pts (−21 % et −30 % en relatif), couverture de la fenêtre (b) dans la bande. Les deux reculs sont admis : le premier ne se confirme pas sur la campagne complète, le second est d'un adversaire sur 144.
- **Critère 11** : les temps de la CI sont 1,7 à 2,8 fois ceux de KM7, y compris pour du code inchangé (planification de `kalis_plan`) ; mesurés tour à tour sur une même machine (trois fois chaque version), 1.0.9 et 1.0.10 ont les mêmes temps (mise à jour après une série, médiane 1,1 à 1,2 ms ; replanification, médiane 0,20 à 0,22 s).

## 5. Accélérateur C de la campagne Python

| Campagne Python complète (90 600 saisons, 50 parts) | Heures-job | Parts |
| --- | --- | --- |
| **Avant** : KM7, Python pur | 73,4 h | 3 230 à 6 359 s |
| **Après** : KM8, accélérateur C | **22,8 h** (durée des jobs : 23,2 h) | 1 351 à 2 596 s (médiane 1 530 s) |

Facteur 3,2, au-delà des ~32 h attendues. Commande de compilation du prompt (`-O2 -fno-fast-math -ffp-contract=off`, jamais `-march=native` ni `-ffast-math`), parts lancées avec `KT_BANC_C=1 PYTHONHASHSEED=0` ; les 50 journaux commencent par `accélérateur C du banc : actif`.

**Preuve d'identité** :

1. Les 90 600 saisons Python accélérées sont identiques, champ par champ, aux 90 600 saisons Dart, qui n'utilisent pas l'accélérateur.
2. À l'activation, un autotest bit à bit compare le module compilé à une copie neuve de `koach/numerique.py` : erfc sur [−32 ; 32] et dans les queues, norm_ppf, Mulberry32 next et gauss sur 2 000 tirages et 6 graines. Il a réussi dans chaque part. Un module compilé avec contraction en FMA ou `-ffast-math` est refusé et l'accélérateur reste inactif (testé).
3. `tests/test_acceleration.py` passe : trois saisons identiques avec et sans l'accélérateur, empreinte des sources, refus d'un module faux.

`koach/` n'est pas modifié par l'accélérateur. Les campagnes Dart (35,0 h-job) et la variante (2,5 h-job) ne changent pas.

## 6. Relecture indépendante

Sous-agent indépendant, sur le diff complet du lot (Python, Dart, documents, fixtures, accélérateur), avec ses propres sondes :

- **Première relecture : 1 bloquant, 10 non bloquants.**
  - Bloquant B1 : dans la façade Dart, les refus récents de l'adhérence étaient lus au jour interne au lieu du jour versé (écart après un recul). Corrigé : `refusRecents(jour − decalage)`.
  - Non bloquants corrigés : N1 (une séance antidatée isolée décalait l'horloge pour toujours → règle affinée : seule une séance qui suit la dernière séance recule, une saisie hors ordre garde son jour ; jours de séance triés), N5 (borne des excentriques étendue à la plage écrite gardée et aux négatifs lestés, ligne servie comprise), N6 (autotest bit à bit de l'accélérateur à l'activation), N8, N9 (documents).
  - Écrits comme limites : N2 (cascade si le journal n'est jamais réparé), N3 (semaines tirées des jours après un recul), N4 (note pré-remplie lue comme une note), N7 (semaine allégée du banc au jour brut), N10 (graine du test maladie, justifiée par agrégats).
- **Contre-relecture des corrections : 0 bloquant.** Parité Python ↔ Dart à 1e-9 sur 10 scénarios de sondes (rejeu compris) ; clé absente ou fausse = 1.0.9 au bit près ; autotest refusant `-march=native` et `-ffast-math`. Ses 5 remarques non bloquantes sont traitées : séance du même jour que la dernière = jour gardé ; bas de plage sous 4 gardé (3-8 → 3-5) ; phrase de CHANGEMENTS § 11 corrigée ; cascade écrite en limite ; autotest comparé à une copie neuve du module. Après ces correctifs : fixtures de la CI inchangées (0 écart à 1e-9 sur 30 fichiers), critère 10 identique au bit près, J1 toujours 1 recul et 0 hors ordre.

## 7. Ce que KB7 doit savoir

1. **Version** : `kalis_adapt` 1.0.9 = Koach 1.0.10, étiquette `etiquettes/kalis_adapt-v1.0.9`. Paramètres `1.0.10-ref.1`, asset `assets/koach/koach_params_1_0_10.json` (345 clés, SHA-256 `4430580d…8175`), à reprendre avec `koachFichierParametres` ; les tests de l'application qui épinglent la version ou le SHA des paramètres changent.
2. **Aucun changement d'appel obligatoire.** Le journal existant se rejoue tel quel, sans migration ; la nouvelle lecture de la fatigue s'applique à tout le journal au rejeu.
3. **Changement de comportement pour le propriétaire** : dans une séance, les séries tardives des exercices au poids du corps sont en général prévues plus dures ; la cible suit les notes données. La note pré-remplie d'une série non notée est lue comme une vraie note (la fatigue suit alors la cible) : à KB7 de décider s'il verse ces séries sans note.
4. **Garde du temps** : `posterior()['horloge']` = `{decalage, reculs, dernier_recul, hors_ordre}`. Elle évite le pire (modèle figé, coupure invisible) sur un journal non réparé, mais **ne remplace pas la réparation** : origine du temps fixe (`snap.lundi`), jours civils pour `seance_debut`, `semaine_fin`, `seance_manquee`, réparation de la reprise (KJ1, constats 1-2). Si les fins de semaine restent versées en avance, chaque reprise recule de nouveau (`reculs > 1`). Après un recul, les semaines que le moteur tire de ses jours sont décalées (sens prudent). `reculs > 0` ou `hors_ordre > 0` sont utiles en mode développeur.
5. **Excentriques** : un remplaçant de descente seule jamais mesuré est servi à 4-5 répétitions (bas déjà plus petit gardé), dans `remplacants` et dans la ligne servie (`remplace`). Nouveaux symboles Dart : `koachExcentrique`, `koachBorneExcentrique`, `koachExcentriqueRepsMax`.
6. Détail pour l'intégration : `packages/kalis_adapt/docs/INTEGRATION_KM3.md` § 14.

## 8. Limites

- **Critère 10 non tenu sur l'erreur** : 5,34 % (a) et 5,59 % (b) pour un seuil de 3 %. Le lot améliore, il ne règle pas.
- **Effectifs** : n = 122 (a) et 61 (b), un seul pratiquant, un seul export. Un gain de 1,4 à 2,4 pts sur ces effectifs reste à confirmer au prochain export. Ajusté sur des agrégats seulement, vérifié sur le banc synthétique, mais choisi sur ce journal.
- **Notes ouvertes au poids du corps** : toujours prévues trop souvent (79 → 82 % en (a) contre 56 % observées). La fatigue lue sur la note corrige l'écart des notes fermées, pas cette part.
- **Exercices chargés** : notes ouvertes encore prévues trop souvent (26 % contre 7 %, en (a)) ; squat lourd (n = 6) et tests réels (aucun depuis S15) non ajustés : à re-mesurer.
- **Couverture (a)** : 91,8 %, dans la bande mais plus loin du nominal de 90 % qu'en 1.0.9 (89,3 %).
- **Garde du temps** : la cascade (N2), les semaines décalées après un recul (N3) et la note pré-remplie (N4) sont écrites dans `CHANGEMENTS_1_0_10.md` § F et dans la note du contrat ; toutes disparaissent avec un journal réparé (KB7).
- **Banc, reculs admis** : calibration des P(réussite) un peu plus optimiste aux déciles 4, 5 et 7 (2 à 3,6 pts sur 100 graines) ; trois adversaires du profil `street_07` (streetlifting de compétition) moins bien servis qu'en 1.0.9. À surveiller au prochain lot moteur.
- **Banc** : journal monotone par construction (0 recul, 0 hors ordre) : la garde y est vérifiée inerte, pas exercée. Elle est exercée par les tests et les fixtures (Python et Dart).

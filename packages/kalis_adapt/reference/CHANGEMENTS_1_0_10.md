# Lot KM8 — liste exacte des changements de la référence (1.0.9 → 1.0.10)

Base : `moteurs` 266f9626 (référence 1.0.9, `kalis_adapt` 1.0.8). Décision : DECISIONS_CP.md **C17.57** (recalage sur la
mesure KJ1 du journal réel, `pipeline/cp/livraisons/MESURE_2026-12-08.md`, critère 10 jugé sur J2, temps civil).
Portage Dart dans le même lot (`kalis_adapt` 1.0.9). Paramètres `1.0.10-ref.1` : **une clé nouvelle**
(`mesure.fatigue_intra_selon_note`, 345 clés), aucune valeur existante changée. Sans la clé (ou fausse), et sur un
journal monotone, le moteur sert et apprend exactement comme 1.0.9 (testé : `tests/test_km8.py`, fixtures).

Règle de mesure (prompt du lot, C17.33) : rien n'est ajusté sur une valeur individuelle du journal ; seuls des
agrégats de J2 ont guidé le diagnostic, et chaque changement est vérifié sur le banc synthétique.

## A. Fatigue de séance lue sur la note fermée (écarts 3 et 4 de KJ1)

1. **Constat (agrégats de J2, fenêtre a)** : au poids du corps, les notes des séries de rang 4 et plus de
   l'exercice dans la séance étaient prévues ouvertes (« 4 en réserve ou plus ») à 92 %, observées à 42 % ; aux
   rangs 1 à 3 la calibration était juste (75 % contre 78 %, 90 % contre 87 %). La fatigue de séance était donc
   sous-estimée, et ne s'apprenait pas.
2. **Cause (code)** : la fatigue qu'une série laisse dans la séance (`Modele._serie_force`, `t.series_seance`,
   `effort_intra`) était calculée sur la réserve **a posteriori** du filtre. Quand la note est très bruitée (longues
   séries : `bruit_rir_longue_serie_*`, dispersion de la fatigue de séance), l'a posteriori reste près de la
   prévision ; une réserve prévue haute (14 répétitions et plus au poids du corps) ne laissait alors aucune fatigue
   (`exp(-14/1,5)` ≈ 0), la série suivante était prévue aussi facile, et la sensibilité à la fatigue de séance
   (`FI`, écart de l'exercice) ne recevait aucun gradient (`sj` ≈ 0) : un cercle.
3. **Changement** : `mesure.fatigue_intra_selon_note` (vrai) : pour une série notée et réussie dont la note est
   fermée (centre de catégorie < `rir_ouvert`, 10 flammes compris : centre 0), la fatigue de séance se lit sur la
   réserve vraie de la note, `rir_vrai(centre)` (biais appris au moment de la série). Note ouverte, série sans note,
   échec : la réserve a posteriori, comme 1.0.9. Les compartiments de fatigue entre séances et le stimulus gardent
   la réserve a posteriori (le constat ne porte que sur la séance).
4. **Mesure, journal (J2, agrégats publiés dans `pipeline/cp/donnees/critere10_km8_2026-12-08.json`)** :
   erreur de A 6,75 % → 5,34 % (fenêtre a), 8,00 % → 5,59 % (b) ; couverture 89,3 % → 91,8 % (a), 85,2 % → 90,2 %
   (b) ; séries à 1,5 en réserve ou moins 9,9 % → 7,3 % (a), couverture 80,6 % → 87,1 %. Notes au poids du corps :
   écart des notes fermées −6,1 → −5,2 répétitions ; notes ouvertes des séries chargées prévues 32 % → 26 %
   (observées 7 %).
5. **Mesure, banc** (run 48076380337, graines 0-9, 9 060 saisons appariées, même code avec les paramètres de 1.0.9
   puis de 1.0.10 ; bruit des critères mesuré en KR1 entre parenthèses) : e1RM rang 6 3,78 % → 3,78 % (0,15 pt) ;
   mauvais jour 0,86 % → 0,87 % ; convergence 4,580 → 4,592 (0,30) ; couverture 92,94 % → 93,01 % (0,8 pt) ;
   calibration (indicateur) 21,1 → 22,8 pts ; jour J 0,9313 → 0,9323 (0,005) ; sécurité 0 → 0 ; 0 saison
   plantée. Secondaires : erreur des répétitions à six séances 9,49 % → 9,80 %, écart d'effort 3,955 → 3,899,
   alertes de rupture 2,96 → 3,02 pour 100 séances. Briques 6-7 (`banc.validation_koach`, 34 profils × 3 vérités ×
   graines 0-2) : saisons « maladie » où l'alerte mène à la semaine allégée 152 → 157 sur 306 ; fausses alertes sur
   la référence 1,14 → 1,19 pour 100 séances. **Campagne complète** (run 48097534851, 90 600 saisons en Dart et
   en Python, identiques une à une ; `docs/CRITERES_KM8.md`) : 0 saison plantée, critère 7 à 0 ; graines 0-5,
   par rapport à 1.0.9 (KM7) : e1RM 3,74 → 3,74 %, mauvais jour 0,90 → 0,87 %, convergence 4,809 → 4,770,
   couverture 91,90 → 91,85 %, jour J 0,9362 → 0,9365, calibration C13.11.2 11,95 → 11,18 pts. Deux reculs
   chiffrés, admis par la règle du lot (gain du critère 10) : calibration de KM1 12,72 → 20,44 pts sur les graines
   0-5, non confirmée sur 100 graines (9,78 → 8,60 pts ; déciles 4 à 7 plus optimistes de 2 à 3,6 pts) ; critère
   7 bis 131 → 130 adversaires tenus sur 144, mêmes jeux respectés.
6. **Écartés (mesurés sur J2, sans gain ou pire)** : biais proportionnel et bruit des notes appris des seules séries
   chargées (5,7 %, et l'écart au poids du corps s'aggrave) ; projection du biais proportionnel dans ses bornes
   (7,1 % : l'information des notes passe dans la capacité) ; écart-type a priori de l'échelle de courbe par
   exercice 0,30 et 0,40 (5,5 %) ; pente du bruit des longues séries 0,04 (5,4 %) ; fatigue lue sur la note pour les
   compartiments et le stimulus aussi (5,3 %, même résultat, portée plus large : non retenu).

## B. Garde du temps du journal (écart 1 de KJ1, part du moteur)

7. **`Koach.horloge`** `{decalage, reculs, dernier_recul, hors_ordre}`, `Koach.jour_max`, `Koach.jour_seance` (Dart
   `horloge`, `jourMax`, `jourSeance`) ; jour interne d'un événement daté = jour versé + `decalage`
   (`Koach._jour_monotone`). Un `seance_debut` postérieur à la dernière séance mais antérieur au jour le plus
   avancé déjà vu (une `semaine_fin` versée en avance : cadre du journal décalé) est posé à ce jour : recul compté,
   décalage accru d'autant, et gardé pour la suite (les écarts du journal après le recul sont conservés). Un
   `seance_debut` antérieur à la dernière séance (séance oubliée saisie après coup) garde son jour, sans décalage
   (lecture de 1.0.9, `hors_ordre` compté) : une saisie hors ordre ne déplace pas toute la suite du journal (relecture
   N1) ; une séance du même jour que la dernière (séance recommencée après une fin de semaine versée) garde aussi son
   jour, sans compte (contre-relecture). `Seances.jours_seances` gardée dans l'ordre des jours (insertion triée) : la
   séance suivante ne voit plus de fausse coupure (défaut de 1.0.9). Une `semaine_fin` en retard ne recule jamais
   l'horloge (`Modele.avancer` l'ignorait déjà). Dit par `posterior()['horloge']`. Sur le journal de l'application
   (J1), aucune des 9 séances antérieures à une fin de semaine déjà versée ne précède la dernière séance (cadre
   décalé) : la règle y fait 1 recul de 27 jours, aucune séance hors ordre (horloge rejouée avec le code livré). Façade Dart (`_proposition`) : les refus récents de l'adhérence se comptent au jour
   versé (`jour − decalage`), comme les jours des événements `decision` (relecture B1).
8. **Effet** : sur la reprise du journal réel (fins de semaine versées jusqu'au jour 140, reprise datée du jour
   113), le moteur 1.0.9 restait figé au jour 140 et la règle de coupure ne voyait pas les 28 jours : la séance de
   retour était servie entière, mesures et tests permis. 1.0.10 pose la reprise au jour 140 : coupure de 28 jours
   vue, séries réduites (`koach.reprise_coupure`), ni série repère ni test ; plan et état identiques à ceux du
   journal réparé (testé). Sur J1 (journal de l'application, informatif) : 1 recul de 27 jours.
9. **Journal monotone** (banc, J2, journaux de l'application réparés par KB7) : décalage nul, rien ne change
   (vérifié : 0 recul sur les saisons du banc, run a ; J2 identique à 1.0.9 avec les paramètres de 1.0.9).
10. **Coupure longue sur un journal monotone** : vérifiée sans changement nécessaire — séances manquées versées en
   rattrapage, fins de semaine de la coupure, reprise après 14 jours ou plus : séries réduites toute la semaine du
   retour, ni série repère ni test, horloge au jour de la reprise, fatigue rapide retombée ; 13 jours ne sont pas
   une coupure (tests).

## C. Cible de départ a priori des exercices excentriques (C17.56.4)

11. `koach/remplacants.py` `EXCENTRIQUE_REPS_MAX` = 5, `excentrique(id)`, `borne_excentrique` (Dart
   `koachExcentriqueRepsMax`, `koachExcentrique`, `koachBorneExcentrique`) : la plage de départ en répétitions d'un
   remplaçant de descente seule jamais mesuré, d'un exercice écrit qui ne l'est pas, est bornée à 4-5 au-delà de 5,
   quelle que soit son origine : a priori (dips négatifs : 24-30 avant), plage écrite gardée en même unité (traction
   8-10 → traction négative 4-5 ; relecture N5), défaut 6-8 d'un négatif lesté supramaximal ; un bas déjà sous 4 est
   gardé (3-8 → 3-5) ; dans la proposition (`depart`) et dans la ligne servie (`item_remplace`). Un exercice
   excentrique écrit remplacé par un autre garde sa plage ; un remplaçant déjà mesuré n'est pas borné (en même unité,
   il reçoit la plage écrite comme en 1.0.9 ; dans une autre unité, la cible de son historique). Règle lue sur l'identifiant (« negati », « excentrique ») :
   elle rend les 21 exercices `contractionMode: eccentric` du catalogue sauf le depth drop, et aucun autre (testé).
   Choix raisonné : une descente lente se prescrit par séries de 3 à 5. Les isométriques (C17.56.4) : voir § F.

## D. Banc (référence Python) et outils

12. **Accélérateur C de la campagne** (§ 2 bis du lot) : `banc/_kt_num.c` (erfc, norm_ppf, Mulberry32 au bit
   près), `banc/acceleration.py` (activé par `KT_BANC_C=1` si l'empreinte des sources de `koach/numerique.py` est
   celle qui a été vérifiée ; sinon inactif), 4 lignes de `banc/campagne.py` (la campagne écrit
   `accélérateur C du banc : actif|inactif`), `.gitignore` (`_kt_num*.so`), `tests/test_acceleration.py`
   (≥ 1 000 000 valeurs au bit près, queues comprises ; 200 graines × 5 000 tirages ; trois saisons identiques avec
   et sans, hors `duree_s` ; empreinte fausse : inactif). `koach/` n'est pas modifié par l'accélérateur. Relecture N6 :
   à l'activation, autotest bit à bit du module compilé contre Python (`acceleration.autotest` : erfc, norm_ppf,
   Mulberry32, 0,07 s) ; un module compilé avec contraction en FMA (`-march=native -ffp-contract=fast`) est refusé
   (vérifié : écart dès `erfc(−1,984375)`) ; l'empreinte des sources et les valeurs attendues de l'autotest sont lues
   dans une copie neuve de `koach/numerique.py` (justes quand l'accélérateur est déjà branché).
13. `banc/mesures.py` : `first_under` dans l'ordre d'insertion (dict, comme le `<String>{}` de Dart) ; les critères
   qui le lisent n'en dépendent pas (moyenne entière, médiane triée) ; `kalis_bench/tool/km2c3_comparer.py` le
   compare strictement (`--first-under-trie` pour les campagnes d'avant KM8).

## E. Tests

14. `tests/test_briques_6_7_banc.py` : `test_maladie_alerte_et_semaine_allegee` passe sur la graine 0 (vérité a)
   au lieu de 1 : sur les 12 saisons « maladie » du profil (vérités a-c, graines 0-3), la chaîne alerte → « fatigue »
   → semaine allégée passe dans 11 avec 1.0.10, 10 avec la lecture de 1.0.9 ; la graine 1 a désormais une alerte
   avant la maladie (« rien de spécial », élargissement) et plus d'alerte pendant. `banc/acceleration.py` :
   empreinte lue dans une copie neuve de `koach/numerique.py` (juste quand l'accélérateur est déjà branché).
   `kalis_bench` `test/km2_adversaire_test.dart` : sortie Python de la saison adverse recalculée (Koach 1.0.10).
15. `tests/test_km8.py` (14 tests), `test/koach_km8_test.dart` (parité une à une avec `test/fixtures/km8/km8.json`,
   produite par `fixtures/generer_km8.py` : 12 scénarios ; rejeu du journal ; journal réparé ; règle des
   excentriques sur tout le catalogue). Fixtures de parité régénérées (`generer.py`, `generer_km7.py`,
   `test/fixtures/km2c2/generer_km2c2.py`).

## F. Limites (relecture indépendante et mesure)

16. **Semaines tirées des jours après un recul** (relecture N3) : `seance.py` (`ep[0] // 7`, `expo_jour // 7`) et
   `securite.py` (`leve // 7`) comparent des jours internes à `contexte.semaine` ; après un recul (journal non réparé),
   l'écart vaut le décalage (27 jours : environ 4 semaines). Sens prudent dans les cas relus (rampe de zone sous
   douleur plus courte). Rien ne change sur un journal monotone ; KB7 répare le journal.
17. **Note pré-remplie** (relecture N4) : l'application pré-remplit la note cible d'une série non notée ; la fatigue
   de séance suit alors la cible (note fermée). C'est le cas mesuré sur J2 ; la paresse de notation et les notes
   aberrantes n'entrent pas dans cette lecture (elles entrent dans l'observation, comme avant).
17 bis. **Cascade** (relecture N2) : si l'application continue à verser ses fins de semaine dans un cadre en avance
   après la reprise (journal jamais réparé), chaque séance qui suit une telle fin de semaine recule à nouveau
   (décalage 27 → 54 → 81 dans la sonde du relecteur) et la reprise après coupure se répète. Pas observé sur J1
   (1 recul pour 9 séances) ; la réparation du journal par l'application (KB7) l'exclut ; `reculs > 1` le signale.
18. **Semaine allégée du banc Python** (relecture N7) : `banc/extensions_koach.py` passe le jour brut du banc, la
   fenêtre est posée au jour interne ; sans effet tant que le banc est monotone (0 recul, 0 hors ordre sur la
   campagne).
19. **Isométriques sans historique** (C17.56.4) : revues, inchangées. Pour un profil synthétique de niveau 2, les
   134 tenues du banc reçoivent a priori de 5-7 s (planches) à 93-117 s (gainage latéral sur les genoux), L-sit groupé
   69-87 s : rien d'aussi invraisemblable que les 24-30 répétitions des dips négatifs ; à revoir sur relevé.
20. **Notes chargées et arrêt informatif** (écart 5 de KJ1), squat lourd (n = 6) et tests réels (B, aucun depuis
   S15) : non ajustés, à re-mesurer sur le prochain export.


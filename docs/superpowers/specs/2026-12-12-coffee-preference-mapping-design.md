# Conception — Analyse sensorielle et prédiction de la préférence : cafés noirs

Date : 2026-12-12
Statut : proposition à valider

## Intent et pourquoi

Produire une **étude de cas reproductible** qui démontre, à un recruteur en R&D
sensorielle / agroalimentaire, la capacité à mener une analyse complète :
analyse factorielle, prédiction de la préférence, segmentation consommateur,
avec validation honnête et interprétation écrite.

Pourquoi ce jeu de données : il est réel, publié, **CC0**, et assez grand pour
être crédible — 27 cafés, 118 consommateurs, 3 186 dégustations, mesures
physico-chimiques, CATA et JAR. Il provient de Cotter, Ristenpart & Guinard
(2021, *J. Food Sci.*) et Ristenpart, Cotter & Guinard (2022, *Sci. Rep.*),
diffusé sur Zenodo (record 7542610, DOI 10.25338/B8993H).

## Objectifs

1. Un **rapport scientifique rédigé et rendu en LaTeX** (Quarto + XeLaTeX) :
   page de titre, résumé et abstract, sections numérotées, figures et tableaux
   légendés, équations, bibliographie et annexes. Le `.tex` généré est
   versionné à côté du PDF.
2. Quatre analyses rigoureuses : ACP physico-chimie, AFC du CATA, AFM par blocs,
   CAH des produits ; PLS et forêt aléatoire pour la prédiction ; segmentation
   des consommateurs ; analyse de pénalité JAR.
3. Une **valeur ajoutée méthodologique** explicite par rapport aux analyses
   déjà publiées sur ce jeu de données (section dédiée ci-dessous).
4. Une validation sans fuite de données, explicitement documentée.
5. Un dépôt GitHub public qui se clone et se rend à l'identique :
   `renv::restore()` pour R, Quarto + TinyTeX documentés pour le PDF.
6. Des fonctions R testées (`testthat`).

## Non-objectifs

- Pas d'application Shiny, pas d'API, pas de déploiement.
- Pas de collecte de données nouvelles.
- Pas de deep learning.
- Pas de conclusion causale : le plan est observationnel.
- Pas de panel descriptif entraîné (QDA) : le jeu de données n'en contient pas.

## Anti-objectifs (échec même si ça tourne)

- Un R² gonflé par une fuite de données (CATA du même consommateur, même
  dégustation, utilisée pour prédire son liking).
- Surinterprétation avec 27 produits sans test de permutation ni intervalle.
- Un dépôt qui ne se reproduit pas depuis un clone propre.
- Des figures sans interprétation écrite.

## Contraintes

- **R** (version installée) ; packages : `FactoMineR`, `factoextra`, `pls`,
  `ranger`, `lme4`, `dplyr`, `tidyr`, `readr`, `ggplot2`, `testthat`, `renv`,
  `quarto`. Pas de dépendance supplémentaire sans nécessité.
- **LaTeX** : XeLaTeX (installé, avec `latexmk`), packages standards
  (`booktabs`, `longtable`, `graphicx`, `hyperref`, `babel-french`).
- Données : `cotter_dataset.csv`, 3 186 lignes × 48 colonnes, **0 valeur
  manquante**, plan complet 118 × 27 (chaque consommateur a évalué chaque café
  une fois). Identifiants déjà anonymisés.
- Licence : code MIT ; texte, rapport et figures CC-BY-4.0 ; données CC0
  redistribuées avec citation.
- README et rapport en français ; noms de variables, fonctions et commentaires
  de code en anglais.

## Approches considérées

1. **Mozzarella, panel QDA** (8 produits, 161 consommateurs, 37 attributs).
   Écartée : 8 produits rendent l'ACP, la CAH et la prédiction fragiles.
2. **Café, modèle agrégé seulement** (27 produits, PLS sur les moyennes).
   Écartée : validation faible, un seul niveau d'analyse, peu démonstratif.
3. **Café, deux niveaux** (produits + consommateurs, validation groupée par
   consommateur). **Retenue.**

## Positionnement et valeur ajoutée

Trois travaux accompagnent ce jeu de données : Cotter et al. (2021) sur
force/extraction et la segmentation, Ristenpart et al. (2022) sur la
température, et des travaux récents de prédiction du liking par apprentissage
automatique. Une étude de portfolio qui se contente de refaire une ACP et une
régression n'apporte rien. Le rapport ajoutera donc quatre contributions
identifiées comme telles :

1. **AFM multi-blocs + HCPC** (physico-chimie + CATA + JAR) : une carte de
   consensus unique, au lieu de trois analyses séparées, avec des familles de
   cafés décrites sur les mêmes axes. C'est la contribution d'analyse
   factorielle.
2. **Décomposition de la variance** par modèle mixte
   `Liking ~ (1 | Judge) + (1 | Brew)` : quelle part de la préférence vient du
   café, du consommateur, du résidu (ICC). Cet angle répond à une question que
   la prédiction seule ne pose pas : *le liking est-il surtout une affaire de
   produit ou de personne ?* Il plafonne aussi l'espérance de performance d'un
   modèle.
3. **Évaluation prédictive honnête et incertitude** : GroupKFold par
   consommateur, test de permutation, intervalles bootstrap sur le RMSE,
   stabilité des segments (Jaccard), comparaison à la segmentation publiée
   (indice de Rand ajusté). C'est la contribution de rigueur.
4. **Carte de préférence actionnable** `TDS × extraction`, par segment, avec
   zone optimale : la contribution « décision », directement utilisable par un
   torréfacteur.

Le rapport contient une section « Positionnement » qui cite ces travaux et
énonce ces apports sans les surclamer (« à notre connaissance »). Les
affirmations de nouveauté seront vérifiées dans les articles avant rédaction.

## Conception

### Arborescence

```
coffee-preference-mapping/
├── README.md
├── LICENSE                     # MIT (code)
├── LICENSE-text                # CC-BY-4.0 (texte, rapport, figures)
├── CITATION.cff
├── renv.lock
├── data/
│   ├── raw/cotter_dataset.csv  # données brutes, inchangées
│   └── README.md               # source, licence, citation, dictionnaire
├── R/
│   ├── data.R                  # chargement, contrôle, agrégation produit
│   ├── factor_analysis.R       # ACP, AFC, AFM, CAH
│   ├── prediction.R            # PLS, validation groupée, forêt aléatoire
│   ├── preference_mapping.R    # mapping externe par consommateur
│   ├── mixed_models.R          # décomposition de la variance (ICC)
│   ├── segmentation.R          # clusters consommateurs, ARI, pénalités JAR
│   └── plots.R                 # figures réutilisables
├── report/
│   ├── report.qmd              # source du rapport
│   ├── references.bib          # bibliographie
│   ├── report.tex              # LaTeX généré, versionné
│   └── report.pdf              # rendu final (copie dans reports/)
├── reports/report.pdf
├── tests/testthat/             # tests des fonctions
└── docs/superpowers/specs/     # ce document
```

Pas de package R : des scripts sourcés par le rapport. Plus simple à lire et à
maintenir pour ce livrable.

### Préparation (`R/data.R`)

- Contrôles : dimensions, unicité `(Judge, Brew)`, plage du liking 1–9,
  codage binaire du CATA, échelles JAR 1–5.
- Renommage explicite : `Temp` (JAR) → `jar_temp`, `Temp.x` → `target_temp`,
  `TDS__1` → `tds`, `Percent Extraction` → `pe`, `Volume` → `titratable_acidity`.
- Table **produit** (27 lignes) : moyennes des mesures physico-chimiques
  (`tds`, `pe`, `ph`, `titratable_acidity`, `brew_temp`, `pour_temp`,
  `temp_90s`), fréquences CATA (proportion de détections par attribut),
  moyennes JAR, liking moyen, intention d'achat moyenne.
- Table **consommateur × café** (118 × 27) pour la segmentation.
- **Intention d'achat** : variable secondaire descriptive, pas un modèle.
  Corrélation de Spearman avec le liking, moyenne par segment, mention dans le
  rapport.
- Aucune imputation : il n'y a pas de valeur manquante.

### Analyse factorielle (`R/factor_analysis.R`)

1. **ACP** sur la table produit physico-chimique (27 × 7), centrée-réduite.
   Éboulis, biplot, contributions, interprétation de l'espace de conception
   (force/extraction/température/acidité).
2. **AFC** sur le tableau de fréquences CATA (27 × 17), via
   `FactoMineR::CA`. Carte des cafés et des attributs, inertie expliquée.
3. **AFM** (`FactoMineR::MFA`) sur 27 cafés, trois blocs : physico-chimie,
   CATA, JAR. Poids de groupes par défaut, interprétation des axes communs.
4. **CAH** (`Ward.D2`, distance euclidienne) sur les coordonnées AFM.
   Choix de `k` par dendrogramme + silhouette ; description des familles de
   cafés (physico-chimie, attributs dominants, liking moyen).

### Prédiction (`R/prediction.R`)

Trois questions distinctes, une par modèle. Règle commune : pour la ligne
prédite, le modèle ne voit **jamais** une information issue du même
consommateur.

1. **Nouveau café, prédiction intrinsèque (question principale)** :
   `X` = physico-chimie mesurée (7 variables), `Y` = liking moyen (27 cafés).
   PLS, validation **leave-one-product-out**. Référence = moyenne des cafés
   d'entraînement. Q², RMSE, **test de permutation** (999) de la Q². Aucune
   donnée consommateur en `X` : la prédiction est réellement indépendante.
2. **Nouveau café, avec profil perçu (explicatif, pas prédictif)** :
   `X` = physico-chimie + fréquences CATA (27 × 24). Même validation LOPO.
   Sert à classer les descripteurs moteurs (VIP). Le rapport précise que le
   CATA provient des mêmes répondants que le liking : c'est une association
   explicative, pas une validation prédictive indépendante.
3. **Nouveau consommateur, cafés connus** : `X` = physico-chimie produit
   uniquement, `Y` = liking individuel (3 186 lignes). **GroupKFold par
   `Judge`** (5 folds × 10 répétitions). **Référence principale = liking moyen
   du café estimé sur les juges d'entraînement** (et non la moyenne globale),
   pour tester si la physico-chimie apporte quelque chose au-delà de
   l'identité du café. Référence secondaire = moyenne globale. Modèles : PLS
   et forêt aléatoire (`ranger`). Un gain faible est un résultat honnête : il
   sera rapporté comme tel.
4. Les prédictions sont bornées à [1, 9] avant calcul des métriques (échelle
   de liking), et ce choix est documenté.

### Décomposition de la variance (`R/mixed_models.R`)

- Modèles mixtes (`lme4::lmer`) : modèle nul
  `Liking ~ 1 + (1 | Judge) + (1 | Brew)` et modèle avec les paramètres de
  fabrication `Liking ~ tds + pe + brew_temp + (1 | Judge) + (1 | Brew)`.
- Calcul de l'**ICC produit** et de l'**ICC consommateur** à partir des
  composantes de variance ; somme des parts = 1 (testé).
- Intervalles par **bootstrap des consommateurs** (rééchantillonnage des
  juges), 500 réplications.
- Lecture : part du liking attribuable au café, au consommateur, au résidu ;
  plafond réaliste de la prédiction ; justification (ou non) de la
  segmentation.

### Mapping de préférence externe (`R/preference_mapping.R`)

C'est le cœur méthodologique attendu en sensoriel, absent des analyses
séparées ci-dessus.

- Coordonnées produits = 2–3 premiers axes de l'AFM.
- Pour chaque consommateur, régression `liking ~ axes` (27 points) : R²,
  direction de préférence, qualité d'ajustement.
- Validation **leave-one-product-out par consommateur** : prédire le liking du
  café laissé de côté.
- Projection des vecteurs de préférence sur la carte AFM, puis traduction sur
  la carte `TDS × extraction` ; carte moyenne et cartes par segment.
- Les segments instables (Jaccard faible) ne reçoivent pas de carte dédiée.

### Précision des intervalles

Les intervalles sont définis, pas implicites :

- **Niveau produit** : test de permutation sur la Q² (999 permutations) ;
  IC bootstrap à 95 % sur le liking moyen de chaque café (rééchantillonnage
  des consommateurs). Pas d'IC sur la Q² avec 27 produits : ce serait une
  fausse précision, et le rapport l'écrit.
- **Niveau consommateur** : IC bootstrap à 95 % sur RMSE, MAE et R²
  (1 000 rééchantillonnages des juges).
- **Segments** : IC bootstrap sur le liking moyen et stabilité Jaccard
  (500 rééchantillonnages).
- **Pénalités JAR** : IC bootstrap à 95 % sur chaque pénalité
  (1 000 rééchantillonnages des consommateurs).

### Segmentation (`R/segmentation.R`)

- Liking centré par consommateur (soustraction de sa moyenne), puis CAH Ward
  sur les 118 profils. `k` par silhouette (candidats 2–4).
- Description de chaque segment : cafés préférés, zone de `tds`/`pe`/
  température préférée (courbes de réponse), part de l'échantillon.
- Comparaison avec la colonne `Cluster` publiée via l'**indice de Rand ajusté**
  (fonction interne testée, pas de dépendance).
- **Stabilité** : 500 rééchantillonnages bootstrap des consommateurs, indice de
  Jaccard moyen de chaque segment ; un segment instable est signalé comme tel.
- **Carte de préférence actionnable** : liking moyen par segment en fonction de
  `tds` et `pe` (surface de réponse quadratique), avec la zone optimale tracée.
- **Analyse de pénalité JAR** : pour chaque attribut JAR, liking moyen des
  groupes « trop peu » / « juste » / « trop », pénalité = écart au groupe
  « juste », et pourcentage hors-JAR.

### Rapport LaTeX (`report/report.qmd`)

- Sortie `pdf` avec `pdf-engine: xelatex`, `documentclass: article`,
  `lang: fr`, `keep-tex: true` : le `.tex` produit est versionné.
- Page de titre (titre, auteur, date), **résumé français + abstract anglais**,
  mots-clés, sections numérotées, équations, figures et tableaux légendés,
  bibliographie `references.bib` (citeproc), annexes (dictionnaire des
  variables, `sessionInfo()`).
- Tableaux avec `knitr::kable(..., booktabs = TRUE)` ; pas de dépendance
  supplémentaire.
- Plan : contexte et données → positionnement → audit → analyse factorielle →
  décomposition de la variance → prédiction → segmentation et pénalités →
  carte de préférence → limites → reproductibilité.
- Chaque figure est suivie d'une interprétation en 2–5 phrases. Le README
  reprend les 3 figures clés et les résultats chiffrés principaux.

### Tests (`tests/testthat/`)

- `data.R` : dimensions attendues, 0 NA, unicité `(Judge, Brew)`, plages.
- `factor_analysis.R` : nombre de lignes/colonnes des sorties, inertie > 0,
  reproductibilité avec graine.
- `prediction.R` : longueur des prédictions, folds sans consommateur partagé,
  RMSE calculée sur un cas jouet.
- `preference_mapping.R` : une prédiction LOPO par observation, aucune
  information du consommateur testé dans les prédicteurs.
- `mixed_models.R` : ICC dans [0, 1], somme des parts = 1, résultat
  reproductible sur un jeu jouet.
- `segmentation.R` : ARI = 1 pour des partitions identiques, ARI ≈ 0 pour des
  partitions indépendantes ; pénalité correcte sur un cas jouet.

### Validation finale

- `renv::restore()` puis `quarto render report/report.qmd` depuis un clone
  propre, avec R, Quarto et TinyTeX documentés dans le README ;
  `testthat::test_dir("tests/testthat")` vert.
- Vérifier que le PDF et le `.tex` sont produits, que le `.tex` compile seul et
  que les références bibliographiques sont résolues (pas de `[?]`).
- Vérifier qu'aucune variable CATA individuelle n'entre dans le modèle
  consommateur.
- Relire chaque conclusion contre les chiffres du rapport.

## Ce qui reste au builder

- Nombre de composantes PLS, `k` de la CAH, thème graphique et palette
  accessible, graines aléatoires.
- Gabarit LaTeX (marges, police, en-tête) et style des tableaux.
- Nom exact du dépôt et de l'auteur dans `CITATION.cff` (à confirmer).
- Découpage éventuel du rapport en plusieurs fichiers si un seul devient trop
  long.

## Risques et limites assumés

- 27 produits : puissance limitée au niveau produit ; le test de permutation
  et les intervalles sont obligatoires, les conclusions restent prudentes.
- Le CATA est produit par les consommateurs, pas par un panel entraîné : on
  parle de « profil perçu », jamais de « profil sensoriel vrai ». Le CATA
  venant des mêmes répondants que le liking, le modèle qui l'utilise est
  explicatif et non une validation prédictive indépendante.
- Les échelles JAR sont ordinales ; les moyennes sont traitées comme
  quantitatives avec mention explicite.
- Le liking est borné 1–9 ; les modèles linéaires peuvent sortir de la plage,
  d'où le bornage documenté.
- Modèles mixtes : convergence singulière possible (variance proche de 0) ;
  dans ce cas, simplifier le modèle et le signaler, sans masquer l'avertissement.
- Chaîne LaTeX : XeLaTeX et les polices doivent être présents ; la procédure
  d'installation (TinyTeX) est documentée dans le README.
- Les apports revendiqués dans la section « Positionnement » seront vérifiés
  dans les articles cités avant rédaction, pour éviter tout surclaim.

## Livraison GitHub

Dépôt public `coffee-preference-mapping`, branche `main`, historique de commits
lisible. `gh` devra être authentifié (`gh auth login`) avant le push.

# Préférence consommateur et profil sensoriel : 27 cafés noirs

Étude reproductible d'analyse sensorielle sur un jeu de données public :
3 186 dégustations, 118 consommateurs, 27 cafés noirs préparés selon un plan
factoriel complet (3 températures × 3 concentrations × 3 taux d'extraction).

**Rapport complet : [`report/report.pdf`](report/report.pdf)** (LaTeX, français,
résumé anglais).

[![Première page du rapport](report/preview.png)](report/report.pdf)

Projet réalisé par **Benjamin Hin**.

## La question

Qu'est-ce qui, dans un café, explique qu'on l'aime ? Et surtout : qu'est-ce qui
est réellement *prédictible* — le produit moyen, ou la personne ?

## Résultats principaux

| Question | Résultat |
|---|---|
| Part de variance attribuée au café | **1,6 %** (IC bootstrap 1,2–3,4 %) |
| Part attribuée au juge | **16,9 %** (IC bootstrap 12,0–22,1 %) |
| Part résiduelle (interaction juge × café) | **81,5 %** |
| Liking moyen prédit par la physico-chimie (PLS, LOPO) | **Q² = 0,33** ; permutation p = 0,002 |
| Liking moyen prédit par physico-chimie + CATA | **Q² = 0,56** ; p = 0,001 |
| Liking individuel prédit (GroupKFold par juge) | **R² ≈ 0**, RMSE 1,73 = moyenne du café |
| Segments de consommateurs | 2 segments (60 / 58), Jaccard ≈ 0,51, ARI = 0,29 |
| Pénalité JAR dominante | intensité « trop intense » : **−1,86** point de liking |

Le résultat central est un résultat de mesure : avec 27 produits, on prédit bien
le liking *moyen* d'un café, pas la note d'une personne. Le rapport documente ce
constat au lieu de le masquer.

## Ce que l'étude fait de plus

1. **AFM multi-blocs** : physico-chimie, CATA et JAR analysés ensemble.
2. **Décomposition de la variance** par modèles mixtes, avec bootstrap par juges.
3. **Validation sans fuite** : LOPO produit, GroupKFold par juge, baseline
   « moyenne du café » calculée sur les juges d'entraînement seulement,
   intervalles bootstrap et tests de permutation.
4. **Carte de décision** : pénalités JAR et surface de préférence TDS ×
   extraction par segment.

## Structure du dépôt

```
R/                  fonctions d'analyse (data, facteur, mixte, prédiction,
                    préférence, segmentation, figures) + run_analysis.R
report/report.qmd   rapport Quarto → PDF LaTeX (keep-tex)
report/report.tex   version LaTeX générée, versionnée
report/results.rds  résultats mis en cache par run_analysis.R
report/figures/     figures PDF
tests/testthat/     70+ assertions sur données, modèles et figures
data/raw/           données brutes CC0, non modifiées
```

## Reproduire

```bash
Rscript -e 'renv::restore()'      # dépendances figées (renv.lock)
Rscript R/run_analysis.R          # calculs + figures (~5 min)
quarto render report/report.qmd   # PDF + .tex
Rscript -e 'testthat::test_dir("tests/testthat")'
```

Prérequis : R ≥ 4.2, Quarto, XeLaTeX.

## Données

- Ristenpart, Cotter & Guinard, *Consumer preference data for black coffee*,
  Zenodo [7542610](https://zenodo.org/records/7542610),
  DOI [10.25338/B8993H](https://doi.org/10.25338/B8993H), **CC0 1.0**.
- 3 186 lignes × 48 colonnes, aucune valeur manquante.
- Dictionnaire des variables : [`data/README.md`](data/README.md).

## Publications liées

- Cotter et al. (2021), *J. Food Sci.* 86(1):194–205,
  [doi](https://doi.org/10.1111/1750-3841.15561) — préférence et force du café.
- Ristenpart et al. (2022), *Sci. Rep.* 12:20621,
  [doi](https://doi.org/10.1038/s41598-022-23904-4) — effet de la température.
- Gunning et al. (2026), *npj Sci. Food* 10,
  [doi](https://doi.org/10.1038/s41538-026-00779-7) — prédiction du liking par IA.

## Limites

Une note par couple juge × café (le résidu confond bruit et interaction),
27 produits seulement, CATA et liking recueillis auprès des mêmes juges,
segments peu séparés (silhouette 0,04), plage de liking étroite (5,16–6,41 sur
9). La surface de préférence est descriptive et bute sur les bords du plan
expérimental.

## Licences

Code : MIT. Texte, rapport et figures : CC-BY-4.0. Données : CC0 1.0.

## Citer

Voir [`CITATION.cff`](CITATION.cff).

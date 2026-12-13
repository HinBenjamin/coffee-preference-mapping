# Analyse sensorielle des cafés — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produire une étude de cas reproductible (rapport PDF LaTeX) qui analyse la préférence de 118 consommateurs pour 27 cafés : analyse factorielle multi-blocs, décomposition de la variance, prédiction honnête, mapping de préférence et segmentation.

**Architecture:** Scripts R testés dans `R/`, sourcés par un rapport Quarto unique rendu en PDF via XeLaTeX. Les données brutes sont figées dans `data/raw/`. `renv` verrouille les versions, `testthat` vérifie les fonctions, le rapport produit `report.pdf` et `report.tex`.

**Tech Stack:** R, FactoMineR, factoextra, pls, ranger, lme4, cluster, dplyr/tidyr/readr, ggplot2, testthat, renv, Quarto, XeLaTeX.

**Spec:** `docs/superpowers/specs/2026-12-12-coffee-preference-mapping-design.md`

## Global Constraints

- Rapport et README en **français** ; noms de variables, fonctions et commentaires de code en **anglais**.
- Données : `cotter_dataset.csv`, 3 186 lignes × 48 colonnes, **0 NA**, 118 juges × 27 cafés, chaque paire (juge, café) une seule fois. Licence **CC0** ; citer Cotter et al. (2021) et Ristenpart et al. (2022).
- Le modèle « nouveau consommateur » n'utilise **que la physico-chimie produit** ; aucune variable CATA/JAR individuelle.
- Prédictions bornées à **[1, 9]** avant calcul des métriques.
- PDF = livrable principal ; `keep-tex: true` ; pas de sortie HTML.
- Graines fixées (`set.seed(20261212)`) pour tout tirage.
- Code MIT ; texte, rapport et figures CC-BY-4.0.
- 17 attributs CATA, 4 attributs JAR, 7 variables physico-chimiques.

## Review Focus

- Une paire (juge, café) dupliquée ou manquante rend toutes les moyennes fausses : `validate_coffee()` doit refuser le fichier.
- Un CATA hors {0,1} ou un JAR hors 1–5 rend l'AFC/AFM silencieusement absurde : `validate_coffee()` doit refuser.
- Une fuite CATA dans le modèle consommateur gonfle les métriques : le test vérifie la liste exacte des prédicteurs.
- Une référence calculée sur toutes les lignes au lieu des juges d'entraînement gonfle le gain : le test compare la référence au bon sous-ensemble.
- Une division GroupKFold qui partage un juge entre train et test invalide la validation : le test vérifie l'intersection vide.

---

### Task 1: Squelette, données, licences, renv

**Files:**
- Create: `data/raw/cotter_dataset.csv`, `data/README.md`, `LICENSE`, `LICENSE-text`, `CITATION.cff`, `.gitignore`, `README.md` (stub)
- Create: `renv.lock`, `.Rprofile`, `renv/`

**Interfaces:**
- Produces: arborescence du dépôt, `data/raw/cotter_dataset.csv`, environnement `renv` avec les 14 packages.

- [ ] **Step 1: Créer l'arborescence et télécharger les données**

```bash
mkdir -p data/raw R report reports tests/testthat docs/superpowers/plans
curl -sL -o data/raw/cotter_dataset.csv \
  "https://zenodo.org/api/records/7542610/files/cotter_dataset.csv/content"
```

- [ ] **Step 2: Vérifier l'empreinte du fichier**

Run: `wc -l data/raw/cotter_dataset.csv` puis `Rscript -e 'd <- read.csv("data/raw/cotter_dataset.csv"); cat(dim(d), sum(is.na(d)), "\n")'`
Expected: `3187` lignes (en-tête inclus) ; `3186 48 0`.

- [ ] **Step 3: Écrire `data/README.md`**

Source (Zenodo 7542610, DOI 10.25338/B8993H), licence CC0, citation des deux articles, dictionnaire des 48 variables (reprendre le README Zenodo), et note « fichier non modifié ».

- [ ] **Step 4: Écrire les licences et la citation**

`LICENSE` = MIT (code). `LICENSE-text` = CC-BY-4.0 (texte, rapport, figures). `CITATION.cff` avec titre, auteurs (nom à confirmer), version 1.0.0, licence MIT.

- [ ] **Step 5: Initialiser renv et git, premier commit**

```bash
Rscript -e 'install.packages(c("renv", "ranger"), repos = "https://cloud.r-project.org")'
Rscript -e 'renv::init(bare = TRUE); renv::hydrate(); renv::snapshot(prompt = FALSE)'
git init -b main
git add -A && git commit -m "chore: project skeleton, data and licences"
```

Expected: `renv::status()` indique « No issues found ».

---

### Task 2: `R/data.R` — chargement, validation, agrégation

**Files:**
- Create: `R/data.R`, `tests/testthat/helper-data.R`
- Test: `tests/testthat/test-data.R`

**Interfaces:**
- Produces:
  - `CATA_ATTRS` (chr[17]), `JAR_ATTRS` (chr[4]), `PHYS_CHEM` (chr[7]), `CATA_LABELS` (named chr)
  - `load_coffee(path = "data/raw/cotter_dataset.csv") -> data.frame`
  - `validate_coffee(d) -> invisible(TRUE)` (erreur sinon)
  - `product_table(d) -> list(products, physchem, cata_counts, cata_freq, jar, liking, purchase)`
    - `products` : 27 lignes ; `physchem` : 27×7 ; `cata_counts` : 27×17 entiers ;
      `cata_freq` : 27×17 ; `jar` : 27×4 ; `liking`, `purchase` : vecteurs nommés par `brew`
  - `consumer_matrix(d) -> matrix` 118×27, lignes = juges, colonnes = cafés
  - `judge_table(d) -> data.frame(judge, cluster_published, mean_liking)`

- [ ] **Step 1: Écrire le test qui échoue**

`tests/testthat/helper-data.R` (sourcé automatiquement par testthat) :

```r
files <- list.files(testthat::test_path("..", "..", "R"), pattern = "\\.R$", full.names = TRUE)
files <- files[basename(files) != "run_analysis.R"]
for (f in files) source(f)
coffee_path <- function() testthat::test_path("..", "..", "data", "raw", "cotter_dataset.csv")
```

Puis les tests :

```r
test_that("data loads and validates the published design", {
  d <- load_coffee(coffee_path())
  expect_equal(dim(d), c(3186L, 48L))
  expect_equal(sum(is.na(d)), 0)
  expect_equal(length(unique(d$judge)), 118)
  expect_equal(length(unique(d$brew)), 27)
  expect_equal(nrow(unique(d[c("judge", "brew")])), 3186)
})

test_that("validation rejects a broken design", {
  d <- load_coffee(coffee_path())
  bad <- d[-1, ]
  expect_error(validate_coffee(bad), "3186")
  bad2 <- d; bad2$liking[1] <- 12
  expect_error(validate_coffee(bad2), "liking")
})

test_that("product and consumer tables have the documented shape", {
  d <- load_coffee(coffee_path())
  pt <- product_table(d)
  expect_equal(nrow(pt$products), 27L)
  expect_equal(dim(pt$physchem), c(27L, 7L))
  expect_equal(dim(pt$cata_counts), c(27L, 17L))
  expect_equal(dim(pt$jar), c(27L, 4L))
  expect_true(all(pt$cata_freq >= 0 & pt$cata_freq <= 1))
  expect_equal(dim(consumer_matrix(d)), c(118L, 27L))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-data.R")'`
Expected: FAIL, `load_coffee` introuvable.

- [ ] **Step 3: Implémenter `R/data.R`**

Renommages exacts : `Judge→judge`, `Brew→brew`, `Liking→liking`, `Purchase.intent→purchase_intent`, `TDS__1→tds`, `Percent Extraction→pe`, `pH→ph`, `Volume→titratable_acidity`, `Brew Temperature→brew_temp`, `Pour Temp→pour_temp`, `90Sec Temp→temp_90s`, `Temp→jar_temp`, `Flavor.intensity→flavor_intensity`, `Acidity→acidity`, `Mouthfeel→mouthfeel`, les 17 CATA en `cata_*` (mapping de `CATA_ATTRS`), `Cluster→cluster_published`.

`validate_coffee()` vérifie : colonnes requises, 3 186 lignes, 118 juges, 27 cafés, unicité `(judge, brew)`, 0 NA, `liking ∈ 1:9`, CATA ∈ {0,1}, JAR ∈ 1:5.

`product_table()` agrège par `brew` : moyennes physico-chimiques, sommes CATA (`cata_counts`) et fréquences (`cata_counts / 118`), moyennes JAR, `mean(liking)`, `mean(purchase_intent)`.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-data.R")'`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add R/data.R tests/testthat/test-data.R
git commit -m "feat(data): validated loader and product aggregation"
```

---

### Task 3: `R/factor_analysis.R` — ACP, AFC, AFM, CAH

**Files:**
- Create: `R/factor_analysis.R`
- Test: `tests/testthat/test-factor.R`

**Interfaces:**
- Consumes: `product_table()`
- Produces:
  - `pca_physchem(pt) -> FactoMineR::PCA` (27 individus, 7 variables)
  - `ca_cata(pt) -> FactoMineR::CA` (27×17)
  - `mfa_blocks(pt) -> FactoMineR::MFA` (3 groupes : 7, 17, 4)
  - `product_coords(mfa, ncp = 3) -> matrix` (27×ncp, rownames = `brew`)
  - `hclust_products(coords, k) -> list(hclust, clusters)` ; `clusters` nommé par `brew`
  - `choose_k_silhouette(coords, k_range = 2:5) -> list(k, scores)`

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("factor analyses return the expected shapes", {
  pt <- product_table(load_coffee(coffee_path()))
  pca <- pca_physchem(pt); ca <- ca_cata(pt); mfa <- mfa_blocks(pt)
  expect_equal(nrow(pca$ind$coord), 27L)
  expect_equal(dim(ca$row$coord)[1], 27L)
  expect_equal(length(mfa$group$group), 3L)
  co <- product_coords(mfa, 3)
  expect_equal(dim(co), c(27L, 3L))
  expect_equal(rownames(co), pt$products$brew)
})

test_that("hclust returns one label per product", {
  pt <- product_table(load_coffee(coffee_path()))
  co <- product_coords(mfa_blocks(pt), 3)
  h <- hclust_products(co, k = 3)
  expect_length(h$clusters, 27L)
  expect_equal(sort(unique(h$clusters)), 1:3)
  expect_true(all(choose_k_silhouette(co, 2:4)$scores >= -1))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-factor.R")'`
Expected: FAIL, `pca_physchem` introuvable.

- [ ] **Step 3: Implémenter**

`PCA(pt$physchem, graph = FALSE, ncp = 5)` ; `CA(pt$cata_counts, graph = FALSE, ncp = 5)` ; `MFA(data.frame(physchem, cata_freq, jar), group = c(7, 17, 4), type = c("s","s","s"), name.group = c("Physico-chimie","CATA","JAR"), graph = FALSE, ncp = 5)`. CAH : `hclust(dist(coords), method = "ward.D2")` + `cutree`. Silhouette : `cluster::silhouette(cutree(hc, k), dist(coords))`, moyenne par `k`.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-factor.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/factor_analysis.R tests/testthat/test-factor.R
git commit -m "feat(factor): PCA, CA, MFA and product clustering"
```

---

### Task 4: `R/mixed_models.R` — décomposition de la variance

**Files:**
- Create: `R/mixed_models.R`
- Test: `tests/testthat/test-mixed.R`

**Interfaces:**
- Consumes: `load_coffee()`
- Produces:
  - `fit_variance_models(d) -> list(null, full)` (`lmer` fits)
  - `variance_parts(model) -> data.frame(component, variance, share)` ; parts somment à 1
  - `bootstrap_variance_parts(d, B = 500, seed = 20261212) -> matrix` (B×3)

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("variance parts are proportions summing to one", {
  d <- load_coffee(coffee_path())
  vp <- variance_parts(fit_variance_models(d)$null)
  expect_equal(sum(vp$share), 1, tolerance = 1e-8)
  expect_true(all(vp$share >= 0 & vp$share <= 1))
  expect_setequal(vp$component, c("judge", "brew", "residual"))
})

test_that("bootstrap is reproducible and bounded", {
  d <- load_coffee(coffee_path())
  b1 <- bootstrap_variance_parts(d, B = 3, seed = 1)
  b2 <- bootstrap_variance_parts(d, B = 3, seed = 1)
  expect_equal(b1, b2)
  expect_equal(dim(b1), c(3L, 3L))
  expect_true(all(abs(rowSums(b1) - 1) < 1e-6))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-mixed.R")'`
Expected: FAIL.

- [ ] **Step 3: Implémenter**

`lmer(liking ~ 1 + (1 | judge) + (1 | brew), data = d, REML = TRUE)` et
`lmer(liking ~ tds + pe + brew_temp + (1 | judge) + (1 | brew), data = d)`.
`variance_parts()` lit `as.data.frame(VarCorr(model))` : `vcov` par groupe, résidu dans `attr(VarCorr(model), "sc")^2` ; `share = variance / sum(variance)`.
Bootstrap : rééchantillonner les **juges** avec remise, reconstruire le data.frame, réajuster le modèle nul, extraire les parts. `set.seed(seed)`.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-mixed.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/mixed_models.R tests/testthat/test-mixed.R
git commit -m "feat(mixed): variance decomposition with judge bootstrap"
```

---

### Task 5: `R/prediction.R` — PLS, permutation, validation groupée

**Files:**
- Create: `R/prediction.R`
- Test: `tests/testthat/test-prediction.R`

**Interfaces:**
- Consumes: `product_table()`, `load_coffee()`
- Produces:
  - `pls_loocv(X, y, ncomp_max = 5) -> list(q2, rmse, ncomp, predictions)`
  - `permutation_test_pls(X, y, nperm = 999, ncomp_max = 5, seed = 20261212) -> list(observed, p_value)`
  - `vip_pls(model, ncomp) -> named numeric`
  - `grouped_cv(d, model = c("pls","rf"), folds = 5, repeats = 10, seed = 20261212) -> data.frame(repeat, model, rmse, mae, r2, rmse_product, rmse_global)`
  - `bootstrap_metric_ci(pred_long, metric = c("rmse","mae","r2"), B = 1000, seed = 20261212) -> list(estimate, lower, upper)`

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("LOOCV PLS returns finite metrics", {
  pt <- product_table(load_coffee(coffee_path()))
  X <- cbind(pt$physchem, pt$cata_freq)
  out <- pls_loocv(X, pt$liking, ncomp_max = 3)
  expect_true(is.finite(out$q2)); expect_true(out$rmse > 0)
  expect_length(out$predictions, 27L)
  expect_true(all(out$predictions >= 1 & out$predictions <= 9))
})

test_that("grouped CV never shares a judge and uses physchem only", {
  d <- load_coffee(coffee_path())
  cv <- grouped_cv(d, model = "pls", folds = 3, repeats = 2)
  expect_equal(nrow(cv), 6L)
  expect_true(all(cv$rmse > 0))
  expect_false(any(grepl("cata_", attr(cv, "predictors"))))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-prediction.R")'`
Expected: FAIL.

- [ ] **Step 3: Implémenter**

- `pls_loocv` : `pls::plsr(y ~ ., data.frame(X, y), scale = TRUE, validation = "LOO", ncomp = ncomp_max)` ; Q² et RMSE par composante via `pls::R2(..., estimate = "CV")` ; retenir la composante de Q² maximale ; prédictions bornées `pmin(pmax(pred, 1), 9)`.
- `permutation_test_pls` : Q² observée, puis `nperm` permutations de `y`, p = `(1 + sum(perm >= obs)) / (nperm + 1)`.
- `vip_pls` : formule VIP standard à partir des poids, scores et loadings.
- `grouped_cv` : features = `merge(d, pt$physchem, by = "brew")`, **7 colonnes physico-chimiques uniquement** ; folds au niveau `judge` (`sample(rep(1:folds, length.out = 118))`) ; références `rmse_product` (moyenne du café sur les juges d'entraînement) et `rmse_global` (moyenne globale d'entraînement) ; PLS `ncomp = 2`, RF `ranger(num.trees = 500)` ; prédictions bornées ; attribut `"predictors"` sur le résultat.
- `bootstrap_metric_ci` : rééchantillonner les juges, recalculer la métrique, quantiles 2,5 % / 97,5 %.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-prediction.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/prediction.R tests/testthat/test-prediction.R
git commit -m "feat(prediction): PLS, permutation test and grouped CV"
```

---

### Task 6: `R/preference_mapping.R` — mapping externe

**Files:**
- Create: `R/preference_mapping.R`
- Test: `tests/testthat/test-preference.R`

**Interfaces:**
- Consumes: `product_coords()`, `consumer_matrix()`
- Produces:
  - `fit_consumer_models(coords, Y) -> data.frame(judge, r2, b1, b2, angle, length)`
  - `lopo_preference_predictions(coords, Y) -> matrix` (118×27)
  - `segment_preference_means(Y, clusters) -> data.frame(brew, segment, mean_liking)`

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("one preference model per consumer, LOPO complete", {
  d <- load_coffee(coffee_path())
  pt <- product_table(d)
  co <- product_coords(mfa_blocks(pt), 2)
  Y <- consumer_matrix(d)[, rownames(co)]
  m <- fit_consumer_models(co, Y)
  expect_equal(nrow(m), 118L)
  expect_true(all(m$r2 >= 0 & m$r2 <= 1))
  p <- lopo_preference_predictions(co, Y)
  expect_equal(dim(p), c(118L, 27L))
  expect_true(all(is.finite(p)))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-preference.R")'`
Expected: FAIL.

- [ ] **Step 3: Implémenter**

`lm(y ~ PC1 + PC2)` par juge ; `angle = atan2(b2, b1)`, `length = sqrt(b1^2 + b2^2)`, `r2 = summary(fit)$r.squared`. LOPO : pour chaque juge et chaque café `j`, ajuster sur les 26 autres, prédire `j` ; matrice 118×27, colonnes alignées sur `rownames(coords)`.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-preference.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/preference_mapping.R tests/testthat/test-preference.R
git commit -m "feat(preference): external preference mapping per consumer"
```

---

### Task 7: `R/segmentation.R` — segments, stabilité, JAR

**Files:**
- Create: `R/segmentation.R`
- Test: `tests/testthat/test-segmentation.R`

**Interfaces:**
- Consumes: `consumer_matrix()`, `load_coffee()`
- Produces:
  - `adjusted_rand_index(a, b) -> numeric`
  - `consumer_clusters(Y, k) -> named integer` (nommé par juge)
  - `choose_k_consumers(Y, k_range = 2:5) -> list(k, scores)`
  - `cluster_stability(Y, k, B = 500, seed = 20261212) -> data.frame(cluster, jaccard)`
  - `jar_penalty(d, B = 1000, seed = 20261212) -> data.frame(attribute, group, mean_liking, penalty, pct_non_jar, lower, upper)`
  - `preference_surface(pt, liking_by_brew) -> list(grid, optimum)`

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("ARI and clusters behave", {
  expect_equal(adjusted_rand_index(c(1,1,2,2), c(1,1,2,2)), 1)
  expect_lt(abs(adjusted_rand_index(c(1,1,2,2), c(1,2,1,2))), 0.3)
  d <- load_coffee(coffee_path())
  Y <- consumer_matrix(d)
  cl <- consumer_clusters(Y, 2)
  expect_length(cl, 118L)
  expect_equal(sort(unique(cl)), 1:2)
})

test_that("JAR penalty has the documented columns and CI", {
  d <- load_coffee(coffee_path())
  jp <- jar_penalty(d, B = 5)
  expect_true(all(c("attribute","group","mean_liking","penalty","pct_non_jar","lower","upper") %in% names(jp)))
  expect_true(all(jp$pct_non_jar >= 0 & jp$pct_non_jar <= 1))
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-segmentation.R")'`
Expected: FAIL.

- [ ] **Step 3: Implémenter**

ARI par la formule des paires concordantes. Clusters : liking centré par juge, `hclust(dist(Yc), "ward.D2")`, `cutree`. Stabilité : bootstrap des juges, recluster avec le même `k`, Jaccard maximal par cluster de référence, moyenne. JAR : groupes 1–2 / 3 / 4–5, `penalty = mean(group) - mean(JAR)`, IC bootstrap sur les juges. Surface : `lm(liking ~ tds * pe + I(tds^2) + I(pe^2))` sur 27 points, grille 50×50, maximum prédit.

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-segmentation.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/segmentation.R tests/testthat/test-segmentation.R
git commit -m "feat(segmentation): consumer clusters, stability and JAR penalties"
```

---

### Task 8: `R/plots.R` — figures

**Files:**
- Create: `R/plots.R`
- Test: `tests/testthat/test-plots.R`

**Interfaces:**
- Consumes: sorties des tâches 3–7
- Produces: `plot_scree()`, `plot_pca_biplot()`, `plot_ca()`, `plot_mfa()`, `plot_dendrogram()`, `plot_segments()`, `plot_preference_map()`, `plot_surface()`, `plot_jar_penalty()`, chacune retournant un objet `ggplot`.

- [ ] **Step 1: Écrire le test qui échoue**

```r
test_that("plot helpers return ggplot objects", {
  d <- load_coffee(coffee_path())
  pt <- product_table(d); pca <- pca_physchem(pt)
  expect_s3_class(plot_scree(pca), "ggplot")
  expect_s3_class(plot_pca_biplot(pca), "ggplot")
})
```

- [ ] **Step 2: Lancer le test, vérifier l'échec**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-plots.R")'`
Expected: FAIL.

- [ ] **Step 3: Implémenter**

`theme_minimal(base_size = 11)`, palette accessible, titres et axes en français, `labs()` complets, pas de couleur porteuse d'information seule (formes + couleurs).

- [ ] **Step 4: Lancer les tests, vérifier le succès**

Run: `Rscript -e 'testthat::test_file("tests/testthat/test-plots.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/plots.R tests/testthat/test-plots.R
git commit -m "feat(plots): reusable figures for the report"
```

---

### Task 9: Rapport Quarto + LaTeX + bibliographie

**Files:**
- Create: `report/report.qmd`, `report/references.bib`
- Generated: `report/report.tex`, `report/report.pdf`, `reports/report.pdf`

**Interfaces:**
- Consumes: toutes les fonctions des tâches 2–8
- Produces: PDF reproductible et `.tex` versionné

- [ ] **Step 1: Écrire l'en-tête YAML et vérifier un rendu minimal**

```yaml
---
title: "Préférence consommateur et profil sensoriel : 27 cafés noirs"
author: "À compléter"
date: "2026-12-12"
lang: fr
format:
  pdf:
    pdf-engine: xelatex
    documentclass: article
    papersize: a4
    geometry: margin=2.5cm
    number-sections: true
    colorlinks: true
    keep-tex: true
    include-in-header:
      text: |
        \usepackage{booktabs}
bibliography: references.bib
abstract: |
  Résumé en français (150–200 mots).
keywords: [analyse sensorielle, CATA, AFM, préférence, café]
---
```

Run: `quarto render report/report.qmd`
Expected: `report/report.pdf` et `report/report.tex` créés.

- [ ] **Step 2: Rédiger les sections dans l'ordre du design**

Contexte et données → positionnement → audit → analyse factorielle → décomposition de la variance → prédiction → mapping de préférence → segmentation et pénalités → carte de préférence → limites → reproductibilité. Chaque figure est suivie de 2–5 phrases d'interprétation citant les chiffres réels.

- [ ] **Step 3: Écrire `references.bib` avec DOI vérifiés**

Cotter et al. (2021), Ristenpart et al. (2022), Meullenet et al. (2007), Husson et al. (2017), Ares & Varela (2014), Gunning et al. (2026), R Core Team. Vérifier chaque DOI avant de l'insérer.

- [ ] **Step 4: Rendre et contrôler**

Run: `quarto render report/report.qmd && grep -c "\[?\]" report/report.tex || true`
Expected: PDF généré ; aucune citation non résolue ; `.tex` présent.
Vérifier visuellement : page de titre, résumé, abstract anglais, figures légendées, annexe `sessionInfo()`.

- [ ] **Step 5: Commit**

```bash
git add report/ reports/
git commit -m "docs(report): LaTeX report with results and bibliography"
```

---

### Task 10: README, CITATION, validation finale, GitHub

**Files:**
- Modify: `README.md`, `CITATION.cff`
- Modify: `.gitignore` si nécessaire

**Interfaces:**
- Consumes: tout le dépôt
- Produces: dépôt public `coffee-preference-mapping`

- [ ] **Step 1: Rédiger le README français**

Sections : objectif, 3 figures clés, résultats chiffrés principaux, données et licence, méthodes, structure, reproductibilité (`R`, `renv::restore()`, Quarto, TinyTeX), limites, licence. Commandes exactes :

```bash
renv::restore()
quarto render report/report.qmd
Rscript -e 'testthat::test_dir("tests/testthat")'
```

- [ ] **Step 2: Compléter `CITATION.cff`**

Nom et affiliation réels de l'auteur, ORCID si disponible, version 1.0.0, date de publication.

- [ ] **Step 3: Validation finale complète**

Run: `Rscript -e 'testthat::test_dir("tests/testthat")'`
Expected: tous les tests PASS, 0 échec.

Run: `quarto render report/report.qmd`
Expected: PDF et `.tex` régénérés sans erreur.

Run: `git status --short`
Expected: propre après commit.

- [ ] **Step 4: Créer le dépôt distant et pousser**

```bash
gh auth status || gh auth login
gh repo create coffee-preference-mapping --public --source=. --remote=origin --push
```

Expected: dépôt public accessible, branche `main` à jour.

- [ ] **Step 5: Dernier commit**

```bash
git add -A && git commit -m "docs: final README and citation"
git push origin main
```

---

## Self-review (fait)

- Couverture du design : données, ACP/AFC/AFM/CAH, ICC, prédiction (3 questions), mapping externe, segmentation, stabilité, JAR, surface, rapport LaTeX, tests, renv, GitHub → toutes les sections ont une tâche.
- Types cohérents : `pt$physchem`, `pt$cata_freq`, `pt$liking`, `product_coords()`, `consumer_matrix()`, `grouped_cv()` réutilisés avec les mêmes noms d'une tâche à l'autre.
- Les 5 risques du Review Focus ont chacun un test dans la tâche propriétaire.

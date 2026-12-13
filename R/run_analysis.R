# Run the full analysis and cache results for the report.
# Usage: Rscript R/run_analysis.R
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) {
  if (!grepl("run_analysis", f)) source(f)
}

set.seed(20261212)
dir.create("report/figures", showWarnings = FALSE, recursive = TRUE)

d <- load_coffee("data/raw/cotter_dataset.csv")
pt <- product_table(d)

## Factor analyses -----------------------------------------------------------
pca <- pca_physchem(pt)
ca <- ca_cata(pt)
mfa <- mfa_blocks(pt)
co3 <- product_coords(mfa, 3)
ks <- choose_k_silhouette(co3, 2:5)
hc <- hclust_products(co3, ks$k)
product_clusters <- hc$clusters

## Variance decomposition ---------------------------------------------------
vm <- fit_variance_models(d)
vp_null <- variance_parts(vm$null)
vp_full <- variance_parts(vm$full)
bv <- bootstrap_variance_parts(d, B = 500)
bv_ci <- apply(bv, 2, stats::quantile, probs = c(.025, .975), na.rm = TRUE)

## Product-level prediction -------------------------------------------------
Xp <- pt$physchem
lo1 <- pls_loocv(Xp, pt$liking, 5)
per1 <- permutation_test_pls(Xp, pt$liking, 999, 5)
Xpc <- cbind(pt$physchem, pt$cata_freq)
lo2 <- pls_loocv(Xpc, pt$liking, 5)
per2 <- permutation_test_pls(Xpc, pt$liking, 999, 5)
vip <- sort(vip_pls(lo2$model, lo2$ncomp), decreasing = TRUE)

## Consumer-level validation ------------------------------------------------
cvp <- grouped_cv(d, "pls", 5, 10)
cvr <- grouped_cv(d, "rf", 5, 10)
cip <- bootstrap_metric_ci(attr(cvp, "rows"), "rmse", 500)
cir <- bootstrap_metric_ci(attr(cvr, "rows"), "rmse", 500)

## External preference mapping ----------------------------------------------
Y <- consumer_matrix(d)[, rownames(co3)]
pm <- fit_consumer_models(co3, Y)
lp <- lopo_preference_predictions(co3, Y)
lopo_r2 <- 1 - rowSums((Y - lp)^2) / rowSums((Y - rowMeans(Y))^2)
lopo_rmse <- sqrt(rowMeans((Y - lp)^2))

## Segmentation -------------------------------------------------------------
kcon <- choose_k_consumers(Y, 2:5)
cl <- consumer_clusters(Y, kcon$k)
jt <- judge_table(d)
ari <- adjusted_rand_index(cl, jt$cluster_published[match(names(cl), jt$judge)])
stab <- cluster_stability(Y, kcon$k, B = 500)
jar <- jar_penalty(d, B = 1000)
seg_means <- segment_preference_means(Y, cl)

surf <- lapply(sort(unique(cl)), function(k) {
  rows <- names(cl)[cl == k]
  preference_surface(pt, colMeans(Y[rows, , drop = FALSE]))
})
names(surf) <- sort(unique(cl))

## Figures ------------------------------------------------------------------
fig <- function(p, name, width = 7, height = 5) {
  ggplot2::ggsave(file.path("report/figures", name), p, width = width,
                  height = height, device = "pdf")
}

fig(plot_scree(pca), "fig-scree.pdf")
fig(plot_pca_biplot(pca), "fig-pca.pdf")
fig(plot_ca(ca), "fig-ca.pdf")
fig(plot_mfa(mfa), "fig-mfa.pdf")
fig(plot_dendrogram(hc$hclust, ks$k), "fig-dendro.pdf")
fig(plot_segments(seg_means), "fig-segments.pdf", width = 8)
fig(plot_preference_map(co3, pm), "fig-prefmap.pdf")
fig(plot_surface(surf[[1]]), "fig-surface-s1.pdf")
fig(plot_surface(surf[[2]]), "fig-surface-s2.pdf")

jar_lab <- jar
jar_lab$attribute <- unname(JAR_LABELS[jar$attribute])
fig(plot_jar_penalty(jar_lab), "fig-jar.pdf")

vp <- rbind(
  data.frame(model = "Modèle nul", vp_null),
  data.frame(model = "Modèle complet", vp_full)
)
vp$model <- factor(vp$model, levels = c("Modèle nul", "Modèle complet"))
vp$component <- factor(vp$component, levels = c("judge", "brew", "residual"),
                       labels = c("Juge", "Café", "Résidu"))
fig(
  ggplot2::ggplot(vp, ggplot2::aes(x = .data$model, y = .data$share,
                                   fill = .data$component)) +
    ggplot2::geom_col(position = "stack") +
    ggplot2::scale_fill_brewer(palette = "Set2") +
    ggplot2::labs(x = NULL, y = "Part de la variance totale",
                  fill = "Composante",
                  title = "Décomposition de la variance du liking") +
    theme_sensory(),
  "fig-variance.pdf"
)

## Cache --------------------------------------------------------------------
res <- list(
  dim = dim(d), n_judge = length(unique(d$judge)), n_brew = length(unique(d$brew)),
  liking_mean = mean(d$liking), liking_sd = sd(d$liking),
  purchase_mean = mean(d$purchase_intent),
  pca_eig = pca$eig, ca_eig = ca$eig, mfa_eig = mfa$eig,
  mfa_group = mfa$group$contrib,
  ks = ks, product_clusters = product_clusters,
  vp_null = vp_null, vp_full = vp_full, bv_ci = bv_ci,
  lo1 = lo1[c("q2", "rmse", "ncomp")], per1 = per1[c("observed", "p_value")],
  lo2 = lo2[c("q2", "rmse", "ncomp")], per2 = per2[c("observed", "p_value")],
  vip = vip, cvp = cvp, cvr = cvr, cip = cip, cir = cir,
  pm_r2 = summary(pm$r2), pm_median_r2 = median(pm$r2),
  lopo_r2 = summary(lopo_r2), lopo_rmse = summary(lopo_rmse),
  kcon = kcon, cl_sizes = table(cl), ari = ari, stab = stab,
  jar = jar, seg_means = seg_means, surf = surf
)
saveRDS(res, "report/results.rds")
cat("results.rds written; figures in report/figures\n")

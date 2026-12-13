pca_physchem <- function(pt) {
  FactoMineR::PCA(pt$physchem, graph = FALSE, ncp = 5)
}

ca_cata <- function(pt) {
  counts <- pt$cata_counts
  counts <- counts[rowSums(counts) > 0, colSums(counts) > 0, drop = FALSE]
  FactoMineR::CA(counts, graph = FALSE, ncp = 5)
}

mfa_blocks <- function(pt) {
  df <- data.frame(pt$physchem, pt$cata_freq, pt$jar, check.names = FALSE)
  rownames(df) <- pt$products$brew
  FactoMineR::MFA(
    df,
    group = c(ncol(pt$physchem), ncol(pt$cata_freq), ncol(pt$jar)),
    type = c("s", "s", "s"),
    name.group = c("Physico-chimie", "CATA", "JAR"),
    graph = FALSE,
    ncp = 5
  )
}

product_coords <- function(mfa, ncp = 3) {
  co <- mfa$ind$coord[, seq_len(ncp), drop = FALSE]
  rownames(co) <- rownames(mfa$ind$coord)
  co
}

hclust_products <- function(coords, k) {
  hc <- stats::hclust(stats::dist(coords), method = "ward.D2")
  clusters <- stats::cutree(hc, k = k)
  list(hclust = hc, clusters = clusters)
}

choose_k_silhouette <- function(coords, k_range = 2:5) {
  d <- stats::dist(coords)
  scores <- vapply(k_range, function(k) {
    cl <- stats::cutree(stats::hclust(d, method = "ward.D2"), k = k)
    mean(cluster::silhouette(cl, d)[, "sil_width"])
  }, numeric(1))
  names(scores) <- k_range
  list(k = as.integer(k_range[which.max(scores)]), scores = scores)
}

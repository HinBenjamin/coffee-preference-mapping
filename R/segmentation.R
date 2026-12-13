adjusted_rand_index <- function(a, b) {
  tab <- table(a, b)
  n <- sum(tab)
  choose2 <- function(x) sum(choose(x, 2))
  idx <- choose2(tab)
  exp_idx <- choose2(rowSums(tab)) * choose2(colSums(tab)) / choose(n, 2)
  max_idx <- 0.5 * (choose2(rowSums(tab)) + choose2(colSums(tab)))
  (idx - exp_idx) / (max_idx - exp_idx)
}

consumer_clusters <- function(Y, k) {
  Yc <- Y - rowMeans(Y)
  hc <- stats::hclust(stats::dist(Yc), method = "ward.D2")
  cl <- stats::cutree(hc, k = k)
  names(cl) <- rownames(Y)
  cl
}

choose_k_consumers <- function(Y, k_range = 2:5) {
  Yc <- Y - rowMeans(Y)
  d <- stats::dist(Yc)
  scores <- vapply(k_range, function(k) {
    cl <- stats::cutree(stats::hclust(d, method = "ward.D2"), k = k)
    mean(cluster::silhouette(cl, d)[, "sil_width"])
  }, numeric(1))
  names(scores) <- k_range
  list(k = as.integer(k_range[which.max(scores)]), scores = scores)
}

cluster_stability <- function(Y, k, B = 500, seed = 20261212) {
  set.seed(seed)
  ref <- consumer_clusters(Y, k)
  judges <- rownames(Y)
  res <- matrix(NA_real_, nrow = B, ncol = k)
  for (b in seq_len(B)) {
    drawn <- sample(judges, length(judges), replace = TRUE)
    Yb <- Y[drawn, , drop = FALSE]
    rownames(Yb) <- paste0("b", seq_along(drawn))
    clb <- consumer_clusters(Yb, k)
    for (g in seq_len(k)) {
      a <- ref[drawn] == g
      jac <- vapply(seq_len(k), function(h) {
        bset <- clb == h
        union <- sum(a | bset)
        if (union == 0) 0 else sum(a & bset) / union
      }, numeric(1))
      res[b, g] <- max(jac)
    }
  }
  data.frame(cluster = seq_len(k), jaccard = colMeans(res, na.rm = TRUE))
}

jar_penalty <- function(d, B = 1000, seed = 20261212) {
  set.seed(seed)
  judges <- unique(d$judge)
  groups <- c("trop peu", "juste", "trop")
  out <- list()
  for (attr in JAR_ATTRS) {
    x <- d[[attr]]
    g <- cut(x, c(0, 2, 3, 5), labels = groups)
    means <- tapply(d$liking, g, mean)[groups]
    pct <- mean(g != "juste")
    boot <- vapply(seq_len(B), function(i) {
      drawn <- sample(judges, length(judges), replace = TRUE)
      sub <- do.call(rbind, lapply(drawn, function(j) d[d$judge == j, ]))
      gg <- cut(sub[[attr]], c(0, 2, 3, 5), labels = groups)
      m <- tapply(sub$liking, gg, mean)[groups]
      c(m["trop peu"] - m["juste"], m["trop"] - m["juste"])
    }, numeric(2))
    q <- apply(boot, 1, stats::quantile, probs = c(0.025, 0.975), na.rm = TRUE)
    out[[attr]] <- data.frame(
      attribute = attr,
      group = groups,
      mean_liking = as.numeric(means),
      penalty = c(means["trop peu"] - means["juste"], 0, means["trop"] - means["juste"]),
      pct_non_jar = pct,
      lower = c(q[1, 1], 0, q[1, 2]),
      upper = c(q[2, 1], 0, q[2, 2])
    )
  }
  do.call(rbind, out)
}

preference_surface <- function(pt, liking_by_brew) {
  df <- data.frame(
    liking = as.numeric(liking_by_brew[pt$products$brew]),
    tds = pt$products$tds,
    pe = pt$products$pe
  )
  fit <- stats::lm(liking ~ tds * pe + I(tds^2) + I(pe^2), data = df)
  grid <- expand.grid(
    tds = seq(min(df$tds), max(df$tds), length.out = 50),
    pe = seq(min(df$pe), max(df$pe), length.out = 50)
  )
  grid$pred <- as.numeric(stats::predict(fit, newdata = grid))
  list(grid = grid, optimum = grid[which.max(grid$pred), c("tds", "pe", "pred")], model = fit)
}

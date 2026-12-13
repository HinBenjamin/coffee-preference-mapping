fit_consumer_models <- function(coords, Y) {
  stopifnot(ncol(coords) >= 2L, ncol(Y) == nrow(coords))
  X <- as.data.frame(coords[, 1:2, drop = FALSE])
  do.call(rbind, lapply(seq_len(nrow(Y)), function(i) {
    df <- data.frame(y = as.numeric(Y[i, ]), X, check.names = FALSE)
    fit <- stats::lm(y ~ ., data = df)
    b <- stats::coef(fit)[-1]
    data.frame(
      judge = rownames(Y)[i],
      r2 = summary(fit)$r.squared,
      b1 = unname(b[1]),
      b2 = unname(b[2]),
      angle = atan2(unname(b[2]), unname(b[1])),
      length = sqrt(sum(b^2))
    )
  }))
}

lopo_preference_predictions <- function(coords, Y) {
  stopifnot(ncol(coords) >= 2L, ncol(Y) == nrow(coords))
  X <- as.data.frame(coords[, 1:2, drop = FALSE])
  n <- nrow(Y)
  p <- ncol(Y)
  out <- matrix(NA_real_, nrow = n, ncol = p, dimnames = dimnames(Y))
  for (i in seq_len(n)) {
    for (j in seq_len(p)) {
      df <- data.frame(y = as.numeric(Y[i, -j]), X[-j, , drop = FALSE], check.names = FALSE)
      fit <- stats::lm(y ~ ., data = df)
      out[i, j] <- as.numeric(stats::predict(fit, newdata = X[j, , drop = FALSE]))
    }
  }
  out
}

segment_preference_means <- function(Y, clusters) {
  segs <- sort(unique(clusters))
  do.call(rbind, lapply(segs, function(k) {
    rows <- names(clusters)[clusters == k]
    data.frame(
      brew = colnames(Y),
      segment = k,
      mean_liking = colMeans(Y[rows, , drop = FALSE])
    )
  }))
}

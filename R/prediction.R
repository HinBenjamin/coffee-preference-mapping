pls_loocv <- function(X, y, ncomp_max = 5) {
  X <- as.data.frame(X, check.names = FALSE)
  dat <- data.frame(y = as.numeric(y), X, check.names = FALSE)
  ncomp <- min(ncomp_max, ncol(X), nrow(dat) - 1)
  mod <- pls::plsr(y ~ ., data = dat, scale = TRUE, validation = "LOO", ncomp = ncomp)
  q2_all <- as.numeric(pls::R2(mod, estimate = "CV")$val)[-1]
  best <- which.max(q2_all)
  pred <- drop(mod$validation$pred[, 1, best])
  pred <- pmin(pmax(pred, 1), 9)
  list(
    q2 = q2_all[best],
    rmse = sqrt(mean((dat$y - pred)^2)),
    ncomp = best,
    predictions = pred,
    model = mod
  )
}

permutation_test_pls <- function(X, y, nperm = 999, ncomp_max = 5, seed = 20261212) {
  observed <- pls_loocv(X, y, ncomp_max)$q2
  set.seed(seed)
  permuted <- replicate(nperm, pls_loocv(X, sample(y), ncomp_max)$q2)
  list(
    observed = observed,
    p_value = (1 + sum(permuted >= observed)) / (nperm + 1),
    null = permuted
  )
}

vip_pls <- function(model, ncomp) {
  w <- model$loading.weights[, seq_len(ncomp), drop = FALSE]
  t <- model$scores[, seq_len(ncomp), drop = FALSE]
  q <- model$loadings[, seq_len(ncomp), drop = FALSE]
  ssy <- colSums(t^2) * colSums(q^2)
  wnorm <- sweep(w^2, 2, colSums(w^2), "/")
  vip <- sqrt(nrow(w) * as.numeric(wnorm %*% (ssy / sum(ssy))))
  stats::setNames(vip, rownames(w))
}

grouped_cv <- function(d, model = c("pls", "rf"), folds = 5, repeats = 10, seed = 20261212) {
  model <- match.arg(model)
  pt <- product_table(d)
  features <- data.frame(brew = pt$products$brew, pt$physchem, check.names = FALSE)
  names(features)[-1] <- paste0("phys_", PHYS_CHEM)
  dat <- merge(d, features, by = "brew", all.x = TRUE)
  predictors <- paste0("phys_", PHYS_CHEM)
  judges <- sort(unique(dat$judge))
  set.seed(seed)
  results <- list()
  rows <- list()
  for (r in seq_len(repeats)) {
    fold_of_judge <- sample(rep(seq_len(folds), length.out = length(judges)))
    names(fold_of_judge) <- judges
    dat$fold <- fold_of_judge[as.character(dat$judge)]
    for (f in seq_len(folds)) {
      train <- dat[dat$fold != f, ]
      test <- dat[dat$fold == f, ]
      global_mean <- mean(train$liking)
      prod_mean <- tapply(train$liking, train$brew, mean)
      base_prod <- unname(prod_mean[test$brew])
      base_prod[is.na(base_prod)] <- global_mean
      base_glob <- rep(global_mean, nrow(test))
      if (model == "pls") {
        fit <- pls::plsr(
          liking ~ ., data = train[, c("liking", predictors), drop = FALSE],
          scale = TRUE, ncomp = 2
        )
        pred <- drop(stats::predict(fit, newdata = test[, predictors, drop = FALSE], ncomp = 2))
      } else {
        fit <- ranger::ranger(
          liking ~ ., data = train[, c("liking", predictors), drop = FALSE],
          num.trees = 500, seed = seed
        )
        pred <- stats::predict(fit, data = test[, predictors, drop = FALSE])$predictions
      }
      pred <- pmin(pmax(pred, 1), 9)
      base_prod <- pmin(pmax(base_prod, 1), 9)
      base_glob <- pmin(pmax(base_glob, 1), 9)
      results[[length(results) + 1]] <- data.frame(
        repeat_id = r, model = model,
        rmse = sqrt(mean((test$liking - pred)^2)),
        mae = mean(abs(test$liking - pred)),
        r2 = 1 - sum((test$liking - pred)^2) / sum((test$liking - mean(test$liking))^2),
        rmse_product = sqrt(mean((test$liking - base_prod)^2)),
        rmse_global = sqrt(mean((test$liking - base_glob)^2))
      )
      rows[[length(rows) + 1]] <- data.frame(
        judge = test$judge, brew = test$brew, liking = test$liking,
        pred = pred, repeat_id = r, model = model
      )
    }
  }
  res <- do.call(rbind, results)
  attr(res, "predictors") <- predictors
  attr(res, "rows") <- do.call(rbind, rows)
  res
}

bootstrap_metric_ci <- function(rows, metric = c("rmse", "mae", "r2"),
                                B = 1000, seed = 20261212) {
  metric <- match.arg(metric)
  compute <- function(x) {
    switch(metric,
      rmse = sqrt(mean((x$liking - x$pred)^2)),
      mae = mean(abs(x$liking - x$pred)),
      r2 = 1 - sum((x$liking - x$pred)^2) / sum((x$liking - mean(x$liking))^2)
    )
  }
  set.seed(seed)
  judges <- unique(rows$judge)
  vals <- vapply(seq_len(B), function(i) {
    drawn <- sample(judges, length(judges), replace = TRUE)
    sub <- do.call(rbind, lapply(drawn, function(j) rows[rows$judge == j, ]))
    compute(sub)
  }, numeric(1))
  ci <- stats::quantile(vals, c(0.025, 0.975), na.rm = TRUE)
  list(estimate = compute(rows), lower = unname(ci[1]), upper = unname(ci[2]))
}

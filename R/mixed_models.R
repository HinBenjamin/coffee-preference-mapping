fit_variance_models <- function(d) {
  null <- lme4::lmer(liking ~ 1 + (1 | judge) + (1 | brew), data = d, REML = TRUE)
  full <- lme4::lmer(
    liking ~ tds + pe + brew_temp + (1 | judge) + (1 | brew),
    data = d, REML = TRUE
  )
  list(null = null, full = full)
}

variance_parts <- function(model) {
  vc <- as.data.frame(lme4::VarCorr(model))
  vars <- stats::setNames(as.numeric(vc$vcov), vc$grp)
  vars <- c(vars, residual = attr(lme4::VarCorr(model), "sc")^2)
  vars <- vars[c("judge", "brew", "residual")]
  data.frame(
    component = names(vars),
    variance = as.numeric(vars),
    share = as.numeric(vars) / sum(vars)
  )
}

bootstrap_variance_parts <- function(d, B = 500, seed = 20261212) {
  set.seed(seed)
  judges <- unique(d$judge)
  out <- matrix(NA_real_, nrow = B, ncol = 3,
                dimnames = list(NULL, c("judge", "brew", "residual")))
  for (b in seq_len(B)) {
    drawn <- sample(judges, length(judges), replace = TRUE)
    parts <- do.call(rbind, lapply(seq_along(drawn), function(i) {
      sub <- d[d$judge == drawn[i], ]
      sub$judge <- i
      sub
    }))
    m <- lme4::lmer(liking ~ 1 + (1 | judge) + (1 | brew), data = parts, REML = TRUE)
    vp <- variance_parts(m)
    out[b, ] <- vp$share[match(c("judge", "brew", "residual"), vp$component)]
  }
  out
}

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

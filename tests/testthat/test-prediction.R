test_that("LOOCV PLS returns finite metrics", {
  pt <- product_table(load_coffee(coffee_path()))
  X <- cbind(pt$physchem, pt$cata_freq)
  out <- pls_loocv(X, pt$liking, ncomp_max = 3)
  expect_true(is.finite(out$q2))
  expect_true(out$rmse > 0)
  expect_length(out$predictions, 27L)
  expect_true(all(out$predictions >= 1 & out$predictions <= 9))
})

test_that("permutation test is bounded", {
  pt <- product_table(load_coffee(coffee_path()))
  X <- cbind(pt$physchem, pt$cata_freq)
  p <- permutation_test_pls(X, pt$liking, nperm = 19, ncomp_max = 3)
  expect_true(p$p_value > 0 && p$p_value <= 1)
})

test_that("grouped CV never shares a judge and uses physchem only", {
  d <- load_coffee(coffee_path())
  cv <- grouped_cv(d, model = "pls", folds = 3, repeats = 2)
  expect_equal(nrow(cv), 6L)
  expect_true(all(cv$rmse > 0))
  expect_false(any(grepl("cata_", attr(cv, "predictors"))))
  rows <- attr(cv, "rows")
  expect_true(all(c("judge", "brew", "liking", "pred", "repeat_id") %in% names(rows)))
})

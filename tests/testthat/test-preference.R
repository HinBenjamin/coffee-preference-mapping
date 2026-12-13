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

test_that("segment means keep one row per brew and segment", {
  d <- load_coffee(coffee_path())
  Y <- consumer_matrix(d)
  cl <- setNames(rep(1:2, length.out = 118), rownames(Y))
  sm <- segment_preference_means(Y, cl)
  expect_equal(nrow(sm), 54L)
  expect_true(all(c("brew", "segment", "mean_liking") %in% names(sm)))
})

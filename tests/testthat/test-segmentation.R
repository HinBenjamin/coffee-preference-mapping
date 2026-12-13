test_that("ARI and clusters behave", {
  expect_equal(adjusted_rand_index(c(1, 1, 2, 2), c(1, 1, 2, 2)), 1)
  expect_equal(adjusted_rand_index(c(1, 1, 2, 2), c(1, 2, 1, 2)), -0.5)
  d <- load_coffee(coffee_path())
  Y <- consumer_matrix(d)
  cl <- consumer_clusters(Y, 2)
  expect_length(cl, 118L)
  expect_equal(sort(unique(cl)), 1:2)
  expect_true(all(choose_k_consumers(Y, 2:4)$scores >= -1))
  st <- cluster_stability(Y, 2, B = 3)
  expect_equal(nrow(st), 2L)
  expect_true(all(st$jaccard >= 0 & st$jaccard <= 1))
})

test_that("JAR penalty has the documented columns and CI", {
  d <- load_coffee(coffee_path())
  jp <- jar_penalty(d, B = 5)
  expect_true(all(c("attribute", "group", "mean_liking", "penalty",
                    "pct_non_jar", "lower", "upper") %in% names(jp)))
  expect_true(all(jp$pct_non_jar >= 0 & jp$pct_non_jar <= 1))
  expect_equal(nrow(jp), 12L)
})

test_that("preference surface returns a regular grid and an optimum", {
  pt <- product_table(load_coffee(coffee_path()))
  ps <- preference_surface(pt, pt$liking)
  expect_equal(nrow(ps$grid), 2500L)
  expect_true(all(c("tds", "pe", "pred") %in% names(ps$optimum)))
})

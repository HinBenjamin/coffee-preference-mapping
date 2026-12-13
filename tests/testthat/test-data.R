test_that("data loads and validates the published design", {
  d <- load_coffee(coffee_path())
  expect_equal(dim(d), c(3186L, 48L))
  expect_equal(sum(is.na(d)), 0)
  expect_equal(length(unique(d$judge)), 118)
  expect_equal(length(unique(d$brew)), 27)
  expect_equal(nrow(unique(d[c("judge", "brew")])), 3186)
})

test_that("validation rejects a broken design", {
  d <- load_coffee(coffee_path())
  bad <- d[-1, ]
  expect_error(validate_coffee(bad), "3186")
  bad2 <- d; bad2$liking[1] <- 12
  expect_error(validate_coffee(bad2), "liking")
})

test_that("product and consumer tables have the documented shape", {
  d <- load_coffee(coffee_path())
  pt <- product_table(d)
  expect_equal(nrow(pt$products), 27L)
  expect_equal(dim(pt$physchem), c(27L, 7L))
  expect_equal(dim(pt$cata_counts), c(27L, 17L))
  expect_equal(dim(pt$jar), c(27L, 4L))
  expect_true(all(pt$cata_freq >= 0 & pt$cata_freq <= 1))
  expect_equal(dim(consumer_matrix(d)), c(118L, 27L))
})

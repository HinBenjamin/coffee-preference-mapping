test_that("plot helpers return ggplot objects", {
  d <- load_coffee(coffee_path())
  pt <- product_table(d)
  pca <- pca_physchem(pt)
  expect_s3_class(plot_scree(pca), "ggplot")
  expect_s3_class(plot_pca_biplot(pca), "ggplot")
  expect_s3_class(plot_ca(ca_cata(pt)), "ggplot")
  expect_s3_class(plot_mfa(mfa_blocks(pt)), "ggplot")
})

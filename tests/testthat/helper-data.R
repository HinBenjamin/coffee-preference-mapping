for (f in list.files(testthat::test_path("..", "..", "R"), pattern = "\\.R$", full.names = TRUE)) source(f)
coffee_path <- function() testthat::test_path("..", "..", "data", "raw", "cotter_dataset.csv")

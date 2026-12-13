files <- list.files(testthat::test_path("..", "..", "R"), pattern = "\\.R$", full.names = TRUE)
files <- files[basename(files) != "run_analysis.R"]
for (f in files) source(f)
coffee_path <- function() testthat::test_path("..", "..", "data", "raw", "cotter_dataset.csv")

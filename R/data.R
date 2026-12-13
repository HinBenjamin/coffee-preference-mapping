CATA_ATTRS <- c(
  "cata_tea_floral", "cata_fruit", "cata_citrus", "cata_green_veg",
  "cata_paper_wood", "cata_burnt", "cata_cereal", "cata_nutty",
  "cata_dark_chocolate", "cata_caramel", "cata_bitter", "cata_astringent",
  "cata_roasted", "cata_sour", "cata_thick_viscous", "cata_sweet", "cata_rubber"
)

JAR_ATTRS <- c("jar_temp", "flavor_intensity", "acidity", "mouthfeel")

JAR_LABELS <- c(
  jar_temp = "Température", flavor_intensity = "Intensité aromatique",
  acidity = "Acidité", mouthfeel = "Texture"
)

PHYS_CHEM <- c("tds", "pe", "ph", "titratable_acidity", "brew_temp", "pour_temp", "temp_90s")

CATA_LABELS <- c(
  cata_tea_floral = "Thé/floral", cata_fruit = "Fruité", cata_citrus = "Citrus",
  cata_green_veg = "Verdure", cata_paper_wood = "Papier/bois", cata_burnt = "Brûlé",
  cata_cereal = "Céréales", cata_nutty = "Noisette", cata_dark_chocolate = "Chocolat noir",
  cata_caramel = "Caramel", cata_bitter = "Amer", cata_astringent = "Astringent",
  cata_roasted = "Torréfié", cata_sour = "Acide", cata_thick_viscous = "Épais",
  cata_sweet = "Sucré", cata_rubber = "Caoutchouc"
)

load_coffee <- function(path = "data/raw/cotter_dataset.csv") {
  raw <- readr::read_csv(path, show_col_types = FALSE)
  d <- raw |>
    dplyr::rename(
      judge = Judge,
      cluster_published = Cluster,
      week = Week,
      session = `Session Number`,
      position = Position,
      brew = Brew,
      target_temp = Temp.x,
      target_tds = TDS.x,
      target_pe = PE.x,
      dose = Dose,
      setting = Setting,
      grind = Grind,
      empty_carafe = `Empty Carafe`,
      full_carafe = `Full Carafe`,
      brew_mass = `Brew Mass`,
      tds = TDS__1,
      pe = `Percent Extraction`,
      ph = pH,
      naoh_initial = `Initial NaOH`,
      naoh_final = `Final NaOH`,
      titration_ph = `Titration pH`,
      titratable_acidity = Volume,
      brew_temp = `Brew Temperature`,
      pour_temp = `Pour Temp`,
      temp_90s = `90Sec Temp`,
      liking = Liking,
      jar_temp = Temp,
      flavor_intensity = Flavor.intensity,
      acidity = Acidity,
      mouthfeel = Mouthfeel,
      purchase_intent = Purchase.intent,
      cata_tea_floral = Tea.floral,
      cata_fruit = Fruit,
      cata_citrus = Citrus,
      cata_green_veg = Green.veg,
      cata_paper_wood = Paper.wood,
      cata_burnt = Burnt,
      cata_cereal = Cereal,
      cata_nutty = Nutty,
      cata_dark_chocolate = Dark.chocolate,
      cata_caramel = Caramel,
      cata_bitter = Bitter,
      cata_astringent = Astringent,
      cata_roasted = Roasted,
      cata_sour = Sour,
      cata_thick_viscous = Thick.viscous,
      cata_sweet = Sweet,
      cata_rubber = Rubber
    )
  validate_coffee(d)
  d
}

validate_coffee <- function(d) {
  required <- c("judge", "brew", "liking", PHYS_CHEM, JAR_ATTRS, CATA_ATTRS)
  missing <- setdiff(required, names(d))
  if (length(missing) > 0) {
    stop("validate_coffee: missing columns: ", paste(missing, collapse = ", "))
  }
  if (nrow(d) != 3186L) {
    stop("validate_coffee: expected 3186 rows, got ", nrow(d))
  }
  if (length(unique(d$judge)) != 118L) {
    stop("validate_coffee: expected 118 judges, got ", length(unique(d$judge)))
  }
  if (length(unique(d$brew)) != 27L) {
    stop("validate_coffee: expected 27 brews, got ", length(unique(d$brew)))
  }
  if (anyDuplicated(d[c("judge", "brew")]) > 0) {
    stop("validate_coffee: duplicated (judge, brew) pairs")
  }
  if (anyNA(d)) {
    stop("validate_coffee: missing values found")
  }
  if (any(d$liking < 1 | d$liking > 9)) {
    stop("validate_coffee: liking outside 1-9")
  }
  if (!all(as.matrix(d[CATA_ATTRS]) %in% c(0, 1))) {
    stop("validate_coffee: CATA values must be 0/1")
  }
  if (!all(as.matrix(d[JAR_ATTRS]) %in% 1:5)) {
    stop("validate_coffee: JAR values outside 1-5")
  }
  invisible(TRUE)
}

product_table <- function(d) {
  validate_coffee(d)
  brews <- sort(unique(d$brew))
  n_per_brew <- as.numeric(table(d$brew)[brews])

  mean_block <- function(cols) {
    m <- d |>
      dplyr::group_by(brew) |>
      dplyr::summarise(dplyr::across(dplyr::all_of(cols), mean), .groups = "drop") |>
      dplyr::arrange(brew) |>
      as.data.frame()
    rownames(m) <- m$brew
    m$brew <- NULL
    as.matrix(m)[brews, , drop = FALSE]
  }

  physchem <- mean_block(PHYS_CHEM)
  cata_counts <- mean_block(CATA_ATTRS) * n_per_brew
  cata_counts <- round(cata_counts)
  cata_freq <- sweep(cata_counts, 1, n_per_brew, "/")
  jar <- mean_block(JAR_ATTRS)

  liking <- tapply(d$liking, d$brew, mean)[brews]
  purchase <- tapply(d$purchase_intent, d$brew, mean)[brews]

  products <- data.frame(
    brew = brews,
    physchem,
    cata_freq,
    jar,
    liking_mean = as.numeric(liking),
    purchase_mean = as.numeric(purchase),
    check.names = FALSE
  )

  list(
    products = products,
    physchem = physchem,
    cata_counts = cata_counts,
    cata_freq = cata_freq,
    jar = jar,
    liking = liking,
    purchase = purchase
  )
}

consumer_matrix <- function(d) {
  m <- as.matrix(xtabs(liking ~ judge + brew, data = d))
  storage.mode(m) <- "double"
  m
}

judge_table <- function(d) {
  d |>
    dplyr::group_by(judge) |>
    dplyr::summarise(
      cluster_published = dplyr::first(cluster_published),
      mean_liking = mean(liking),
      .groups = "drop"
    )
}

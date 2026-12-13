theme_sensory <- function() {
  ggplot2::theme_minimal(base_size = 11)
}

plot_scree <- function(pca) {
  eig <- as.data.frame(pca$eig)
  eig$component <- factor(seq_len(nrow(eig)), levels = seq_len(nrow(eig)))
  ggplot2::ggplot(eig, ggplot2::aes(x = .data$component)) +
    ggplot2::geom_col(ggplot2::aes(y = eig[[2]]), fill = "#3B6EA5") +
    ggplot2::geom_line(ggplot2::aes(y = eig[[3]], group = 1), colour = "#C0504D") +
    ggplot2::geom_point(ggplot2::aes(y = eig[[3]]), colour = "#C0504D") +
    ggplot2::labs(
      x = "Composante", y = "Variance expliquée (%)",
      title = "Éboulis de l'ACP physico-chimique"
    ) +
    theme_sensory()
}

plot_pca_biplot <- function(pca) {
  factoextra::fviz_pca_biplot(
    pca, repel = TRUE, col.var = "#C0504D", col.ind = "#3B6EA5",
    title = "ACP du profil physico-chimique"
  ) + theme_sensory()
}

plot_ca <- function(ca) {
  factoextra::fviz_ca_biplot(
    ca, repel = TRUE, col.var = "#C0504D", col.row = "#3B6EA5",
    title = "AFC du profil perçu (CATA)"
  ) + theme_sensory()
}

plot_mfa <- function(mfa) {
  factoextra::fviz_mfa_ind(
    mfa, repel = TRUE, col.ind = "#3B6EA5",
    title = "AFM : physico-chimie, CATA et JAR"
  ) + theme_sensory()
}

plot_dendrogram <- function(hc, k) {
  factoextra::fviz_dend(
    hc, k = k, cex = 0.6, rect = TRUE, show_labels = TRUE,
    main = "CAH des cafés sur les coordonnées AFM"
  ) + theme_sensory()
}

plot_segments <- function(segment_means) {
  ggplot2::ggplot(
    segment_means,
    ggplot2::aes(x = .data$brew, y = .data$mean_liking,
                 colour = factor(.data$segment), group = .data$segment)
  ) +
    ggplot2::geom_line() +
    ggplot2::geom_point(size = 1.8) +
    ggplot2::labs(
      x = "Café (condition de préparation)", y = "Liking moyen",
      colour = "Segment", title = "Profils de liking par segment"
    ) +
    theme_sensory() +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 90, vjust = 0.5, size = 6))
}

plot_preference_map <- function(coords, models) {
  df <- data.frame(brew = rownames(coords), coords, check.names = FALSE)
  scale_factor <- 0.8 * max(abs(coords)) / max(models$length)
  arrows <- data.frame(
    x = 0, y = 0,
    xend = models$b1 * scale_factor,
    yend = models$b2 * scale_factor
  )
  ggplot2::ggplot(df, ggplot2::aes(x = .data$Dim.1, y = .data$Dim.2)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey80") +
    ggplot2::geom_vline(xintercept = 0, colour = "grey80") +
    ggplot2::geom_point(colour = "#3B6EA5", size = 2) +
    ggplot2::geom_text(ggplot2::aes(label = .data$brew), size = 2.6, vjust = -0.6) +
    ggplot2::geom_segment(
      data = arrows, ggplot2::aes(x = .data$x, y = .data$y,
                                  xend = .data$xend, yend = .data$yend),
      inherit.aes = FALSE, colour = "#C0504D", alpha = 0.25,
      arrow = grid::arrow(length = grid::unit(0.12, "cm"))
    ) +
    ggplot2::labs(x = "Dim. 1", y = "Dim. 2",
                  title = "Mapping de préférence externe") +
    theme_sensory()
}

plot_surface <- function(surface) {
  ggplot2::ggplot(surface$grid, ggplot2::aes(x = .data$tds, y = .data$pe, fill = .data$pred)) +
    ggplot2::geom_raster() +
    ggplot2::geom_contour(ggplot2::aes(z = .data$pred), colour = "white", alpha = 0.5) +
    ggplot2::geom_point(
      data = surface$optimum, ggplot2::aes(x = .data$tds, y = .data$pe),
      inherit.aes = FALSE, shape = 21, size = 3, fill = "white", colour = "black"
    ) +
    ggplot2::scale_fill_viridis_c() +
    ggplot2::labs(
      x = "TDS mesurés (%)", y = "Extraction (%)", fill = "Liking prédit",
      title = "Surface de préférence TDS × extraction"
    ) +
    theme_sensory()
}

plot_jar_penalty <- function(jar) {
  df <- jar[jar$group != "juste", ]
  ggplot2::ggplot(
    df,
    ggplot2::aes(x = .data$attribute, y = .data$penalty,
                 fill = .data$group)
  ) +
    ggplot2::geom_col(position = "dodge") +
    ggplot2::geom_errorbar(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      width = 0.2, position = ggplot2::position_dodge(0.9)
    ) +
    ggplot2::coord_flip() +
    ggplot2::labs(
      x = NULL, y = "Pénalité de liking", fill = "Écart au JAR",
      title = "Pénalités JAR (IC bootstrap 95 %)"
    ) +
    theme_sensory()
}

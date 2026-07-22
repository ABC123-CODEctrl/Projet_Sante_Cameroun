## ============================================================
## 00_setup.R
## Chargement des librairies utilisées dans tout le projet
## ============================================================

packages <- c(
  "tidyverse",   # import, wrangling, ggplot2
  "lubridate",   # dates
  "janitor",     # noms de colonnes, doublons
  "scales",      # formatage des axes / labels
  "stringdist"   # correction de fautes de frappe (distance de Levenshtein)
)

invisible(lapply(packages, function(p) {
  if (!requireNamespace(p, quietly = TRUE)) {
    install.packages(p, repos = "https://cloud.r-project.org")
  }
  library(p, character.only = TRUE)
}))

# Chemins standards du projet
path_raw    <- "data/raw/dataset_sante_cameroun.csv"
path_clean  <- "data/clean/dataset_clean.rds"
path_clean_csv <- "data/clean/dataset_clean.csv"
path_fig    <- "outputs/figures"

# ------------------------------------------------------------------
# Palette couleurs "santé" — instance validée (contraste + daltonisme)
# du système de data-viz. Un seul jeu de tokens réutilisé par les
# scripts ggplot2 ET le dashboard Shiny pour une cohérence totale.
# ------------------------------------------------------------------

# Palette catégorielle (ordre fixe, ne jamais permuter) : bleu, orange, aqua,
# jaune, magenta, vert, violet, rouge — validée CVD ΔE ≥ 8 en paires adjacentes
palette_categorielle <- c(
  "#2a78d6", "#eb6834", "#1baf7a", "#eda100",
  "#e87ba4", "#008300", "#4a3aa7", "#e34948"
)

# Rampe séquentielle (une seule teinte, magnitude) : bleu clair -> bleu foncé
palette_sequentielle <- c("#cde2fb", "#9ec5f4", "#5598e7", "#2a78d6", "#184f95")

# Couleurs de statut (fixes, jamais réutilisées comme "série n+1")
palette_statut <- c(
  bon      = "#0ca30c",  # disponibilité médicament, assuré
  alerte   = "#fab219",  # attention modérée
  serieux  = "#ec835a",  # urgence
  critique = "#d03b3b"   # rupture de stock, non assuré
)

# Encre / chrome (clair)
ink_primaire   <- "#0b0b0b"
ink_secondaire <- "#52514e"
ink_muted      <- "#898781"
gridline_col   <- "#e1e0d9"
surface_col    <- "#fcfcfb"

# Couleur principale de marque pour les graphiques à une seule série
couleur_principale <- palette_categorielle[1]

theme_sante <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold", size = rel(1.15), color = ink_primaire),
      plot.subtitle = element_text(color = ink_secondaire, margin = margin(b = 10)),
      plot.caption = element_text(color = ink_muted, size = rel(0.75)),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = gridline_col, linewidth = 0.4),
      strip.text = element_text(face = "bold", color = ink_primaire),
      legend.position = "bottom",
      legend.title = element_text(color = ink_secondaire),
      axis.title = element_text(color = ink_secondaire),
      axis.text = element_text(color = ink_muted),
      plot.background = element_rect(fill = surface_col, color = NA),
      panel.background = element_rect(fill = surface_col, color = NA)
    )
}

cat("Setup terminé : packages chargés, palette santé et thème ggplot prêts.\n")

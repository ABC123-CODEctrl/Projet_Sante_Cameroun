## ============================================================
## global.R — chargement des données et fonctions partagées
## par ui.R et server.R
## ============================================================

library(shiny)
library(bslib)
library(bsicons)
library(dplyr)
library(tidyr)
library(forcats)
library(stringr)
library(lubridate)
library(ggplot2)
library(plotly)
library(DT)
library(scales)
library(shinycssloaders)

## ---- Données ---------------------------------------------------------
df <- readRDS("data/dataset_transformed.rds")
df_raw <- readr::read_csv("data/dataset_sante_cameroun.csv", show_col_types = FALSE)

## ---- Charte graphique "santé" (mêmes tokens que scripts/00_setup.R) ---
palette_categorielle <- c(
  "#2a78d6", "#eb6834", "#1baf7a", "#eda100",
  "#e87ba4", "#008300", "#4a3aa7", "#e34948"
)
palette_statut <- c(
  bon      = "#0ca30c",
  alerte   = "#fab219",
  serieux  = "#ec835a",
  critique = "#d03b3b"
)
ink_primaire   <- "#0b0b0b"
ink_secondaire <- "#52514e"
ink_muted      <- "#898781"
gridline_col   <- "#e1e0d9"
surface_col    <- "#ffffff"
couleur_principale <- palette_categorielle[1]

theme_sante <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold", size = rel(1.05), color = ink_primaire),
      plot.subtitle = element_text(color = ink_secondaire, margin = margin(b = 8), size = rel(0.85)),
      plot.caption = element_text(color = ink_muted, size = rel(0.7)),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = gridline_col, linewidth = 0.35),
      strip.text = element_text(face = "bold", color = ink_primaire),
      legend.position = "bottom",
      legend.title = element_text(color = ink_secondaire, size = rel(0.85)),
      legend.text = element_text(size = rel(0.8)),
      axis.title = element_text(color = ink_secondaire, size = rel(0.9)),
      axis.text = element_text(color = ink_muted, size = rel(0.85)),
      plot.background = element_rect(fill = "transparent", color = NA),
      panel.background = element_rect(fill = "transparent", color = NA),
      text = element_text(family = "Inter")
    )
}

## Habillage plotly cohérent avec la charte (police, fond transparent, sans barre d'outils envahissante)
style_plotly <- function(p, height = NULL) {
  p %>%
    ggplotly(tooltip = "text", height = height) %>%
    layout(
      font = list(family = "Inter, sans-serif", color = ink_secondaire, size = 12),
      paper_bgcolor = "rgba(0,0,0,0)",
      plot_bgcolor  = "rgba(0,0,0,0)",
      margin = list(t = 40),
      legend = list(orientation = "h", y = -0.2, font = list(size = 11))
    ) %>%
    config(displaylogo = FALSE,
           modeBarButtonsToRemove = c("select2d","lasso2d","autoScale2d","hoverCompareCartesian",
                                       "hoverClosestCartesian","toggleSpikelines"))
}

## ---- Listes pour les filtres -------------------------------------------
## On inclut explicitement "Non renseigné" : l'utilisateur choisit lui-même
## s'il veut inclure ou exclure les consultations à données manquantes.
liste_regions       <- levels(df$region_display)
liste_diagnostics    <- levels(df$diagnosis_display)
liste_types_consult  <- df %>% distinct(consultation_type) %>% arrange(consultation_type) %>% pull(consultation_type)
liste_insurance       <- levels(df$insurance_status_display)
date_min <- min(df$consultation_date, na.rm = TRUE)
date_max <- max(df$consultation_date, na.rm = TRUE)

## ---- Fonction utilitaire : stat tile value formatée --------------------
fmt_nombre  <- function(x) format(round(x), big.mark = " ", scientific = FALSE, trim = TRUE)
fmt_pct     <- function(x) paste0(format(round(x, 1), nsmall = 1), "%")
fmt_devise  <- function(x) paste0(format(round(x), big.mark = " ", scientific = FALSE, trim = TRUE), " k FCFA")

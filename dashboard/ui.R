## ============================================================
## ui.R — Dashboard "Observatoire Santé Cameroun"
## Charte graphique clinique, sobre, moderne (bleu santé + accents)
## ============================================================

theme_dashboard <- bs_theme(
  version = 5,
  bg = "#f3f6fa",
  fg = "#0b0b0b",
  primary = "#2a78d6",
  secondary = "#52514e",
  success = "#0ca30c",
  warning = "#fab219",
  danger = "#d03b3b",
  base_font = font_google("Inter", wght = c(400, 500, 600, 700, 800)),
  heading_font = font_google("Inter", wght = c(700, 800)),
  "border-radius" = "14px",
  "card-border-color" = "#e4e9f0"
)

## ---- Panneau de filtres global (sidebar persistante) -------------------
panneau_filtres <- sidebar(
  width = 300,
  title = NULL,
  div(class = "sidebar-title", "Filtres"),
  dateRangeInput(
    "f_dates", "Période de consultation",
    start = date_min, end = date_max,
    min = date_min, max = date_max,
    language = "fr", format = "dd/mm/yyyy", separator = " au "
  ),
  selectizeInput(
    "f_region", "Région",
    choices = liste_regions, selected = liste_regions,
    multiple = TRUE, options = list(plugins = list("remove_button"))
  ),
  selectizeInput(
    "f_diagnosis", "Pathologie",
    choices = liste_diagnostics, selected = liste_diagnostics,
    multiple = TRUE, options = list(plugins = list("remove_button"))
  ),
  selectizeInput(
    "f_consult_type", "Type de consultation",
    choices = liste_types_consult, selected = liste_types_consult,
    multiple = TRUE, options = list(plugins = list("remove_button"))
  ),
  radioButtons(
    "f_insurance", "Statut d'assurance",
    choices = c("Tous" = "Tous", setNames(liste_insurance, liste_insurance)),
    selected = "Tous"
  ),
  hr(),
  div(class = "filtre-note",
      "Les catégories \"Non renseigné\" correspondent aux données manquantes ",
      "du jeu de données brut, conservées par transparence plutôt que supprimées."),
  hr(),
  actionButton("f_reset", "Réinitialiser les filtres", icon = icon("rotate-left"),
               class = "btn-outline-secondary btn-sm w-100")
)

## ---- Bloc KPI réutilisable ----------------------------------------------
kpi_row <- uiOutput("kpi_row")

page_navbar(
  title = tagList(bs_icon("heart-pulse-fill"), "Observatoire Santé Cameroun"),
  theme = theme_dashboard,
  sidebar = panneau_filtres,
  header = tags$head(
    tags$link(rel = "stylesheet", type = "text/css", href = "styles.css"),
    tags$link(rel = "preconnect", href = "https://fonts.googleapis.com")
  ),
  footer = div(
    class = "footer-sante",
    "Observatoire Santé Cameroun — Projet d'analyse de données de santé publique · ",
    "Données simulées à des fins pédagogiques · Généré avec R (Shiny, tidyverse, ggplot2)"
  ),

  ## ============================ VUE D'ENSEMBLE ============================
  nav_panel(
    title = "Vue d'ensemble", icon = bs_icon("speedometer2"),
    div(class = "section-title", h2("Indicateurs clés du programme de santé")),
    div(class = "section-subtitle", "Vision synthétique de l'activité des centres de santé sur la période sélectionnée"),
    kpi_row,
    br(),
    layout_columns(
      col_widths = 12,
      card(
        card_header("Évolution mensuelle des consultations"),
        withSpinner(plotlyOutput("plot_tendance", height = "340px"), color = couleur_principale, type = 6)
      )
    ),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Consultations par région"),
        withSpinner(plotlyOutput("plot_region_overview", height = "380px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Pathologies les plus fréquentes"),
        withSpinner(plotlyOutput("plot_diagnostic_overview", height = "380px"), color = couleur_principale, type = 6)
      )
    )
  ),

  ## ============================ ANALYSE REGIONALE ============================
  nav_panel(
    title = "Analyse régionale", icon = bs_icon("map"),
    div(class = "section-title", h2("Comparaison des régions")),
    div(class = "section-subtitle", "Volume d'activité, rupture de stock et couverture d'assurance par région"),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Volume de consultations"),
        withSpinner(plotlyOutput("plot_region_volume", height = "420px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Taux de rupture de stock de médicaments"),
        withSpinner(plotlyOutput("plot_region_stockout", height = "420px"), color = couleur_principale, type = 6)
      )
    ),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Taux de couverture d'assurance"),
        withSpinner(plotlyOutput("plot_region_insurance", height = "420px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Tableau récapitulatif par région"),
        withSpinner(DTOutput("table_region"), color = couleur_principale, type = 6)
      )
    )
  ),

  ## ============================ PATHOLOGIES ============================
  nav_panel(
    title = "Pathologies", icon = bs_icon("clipboard2-pulse"),
    div(class = "section-title", h2("Analyse des pathologies")),
    div(class = "section-subtitle", "Fréquence, coût et profil démographique par diagnostic"),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Nombre de cas par pathologie"),
        withSpinner(plotlyOutput("plot_diag_freq", height = "400px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Coût moyen de traitement par pathologie"),
        withSpinner(plotlyOutput("plot_diag_cost", height = "400px"), color = couleur_principale, type = 6)
      )
    ),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Âge moyen des patients par pathologie"),
        withSpinner(plotlyOutput("plot_diag_age", height = "400px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Pyramide des âges par genre"),
        withSpinner(plotlyOutput("plot_pyramide", height = "400px"), color = couleur_principale, type = 6)
      )
    )
  ),

  ## ============================ FINANCES & ASSURANCE ============================
  nav_panel(
    title = "Finances & Assurance", icon = bs_icon("cash-coin"),
    div(class = "section-title", h2("Impact financier et couverture d'assurance")),
    div(class = "section-subtitle", "Reste à charge des patients et poids financier de la non-couverture"),
    uiOutput("kpi_row_finances"),
    br(),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Coût facturé vs. reste à charge (assurés / non-assurés)"),
        withSpinner(plotlyOutput("plot_cout_assurance", height = "400px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Distribution des coûts de traitement"),
        withSpinner(plotlyOutput("plot_cout_distribution", height = "400px"), color = couleur_principale, type = 6)
      )
    )
  ),

  ## ============================ QUALITE DES DONNEES ============================
  nav_panel(
    title = "Qualité des données", icon = bs_icon("shield-check"),
    div(class = "section-title", h2("Traçabilité du nettoyage des données")),
    div(class = "section-subtitle",
        "Le jeu de données brut contenait des valeurs manquantes, des doublons, des catégories ",
        "incohérentes et des valeurs aberrantes. Cette page documente le nettoyage effectué ",
        "(non affectée par les filtres, elle reflète l'ensemble du pipeline)."),
    uiOutput("kpi_row_qualite"),
    br(),
    layout_columns(
      col_widths = c(6, 6),
      card(
        card_header("Valeurs manquantes par variable (dataset brut)"),
        withSpinner(plotlyOutput("plot_na_brut", height = "360px"), color = couleur_principale, type = 6)
      ),
      card(
        card_header("Catégories corrigées (avant → après nettoyage)"),
        withSpinner(DTOutput("table_categories_corrigees"), color = couleur_principale, type = 6)
      )
    )
  ),

  ## ============================ EXPLORATEUR ============================
  nav_panel(
    title = "Explorateur", icon = bs_icon("table"),
    div(class = "section-title", h2("Explorateur de données")),
    div(class = "section-subtitle", "Données nettoyées et enrichies, filtrées selon les critères choisis dans le panneau latéral"),
    card(
      card_header(
        div(class = "d-flex justify-content-between align-items-center",
            span("Consultations filtrées"),
            downloadButton("telecharger_donnees", "Télécharger (CSV)", class = "btn-primary btn-sm"))
      ),
      withSpinner(DTOutput("table_explorateur"), color = couleur_principale, type = 6)
    )
  ),

  nav_spacer(),
  nav_item(tags$span(class = "navbar-text", style = "color:rgba(255,255,255,0.85);", textOutput("n_lignes_filtrees", inline = TRUE)))
)

## ============================================================
## server.R — logique réactive du dashboard
## ============================================================

function(input, output, session) {

  ## ---- Réinitialisation des filtres --------------------------------
  observeEvent(input$f_reset, {
    updateDateRangeInput(session, "f_dates", start = date_min, end = date_max)
    updateSelectizeInput(session, "f_region", selected = liste_regions)
    updateSelectizeInput(session, "f_diagnosis", selected = liste_diagnostics)
    updateSelectizeInput(session, "f_consult_type", selected = liste_types_consult)
    updateRadioButtons(session, "f_insurance", selected = "Tous")
  })

  ## ---- Dataset filtré (coeur réactif du dashboard) -------------------
  filtered_df <- reactive({
    req(input$f_region, input$f_diagnosis, input$f_consult_type)

    d <- df %>%
      filter(
        consultation_date >= input$f_dates[1],
        consultation_date <= input$f_dates[2],
        region_display %in% input$f_region,
        diagnosis_display %in% input$f_diagnosis,
        consultation_type %in% input$f_consult_type
      )

    if (input$f_insurance != "Tous") {
      d <- d %>% filter(insurance_status_display == input$f_insurance)
    }
    d
  })

  output$n_lignes_filtrees <- renderText({
    paste0(comma(nrow(filtered_df())), " consultations sélectionnées")
  })

  ## ==================================================================
  ## KPI — Vue d'ensemble
  ## ==================================================================
  output$kpi_row <- renderUI({
    d <- filtered_df()
    n_total       <- nrow(d)
    cout_total     <- sum(d$treatment_cost, na.rm = TRUE)
    taux_stockout   <- if (n_total > 0) mean(d$is_stockout) * 100 else 0
    taux_assurance   <- if (n_total > 0) mean(d$insurance_status == "Insured", na.rm = TRUE) * 100 else 0
    age_moyen         <- if (n_total > 0) mean(d$patient_age, na.rm = TRUE) else NA

    layout_columns(
      col_widths = c(3, 3, 2, 2, 2),
      value_box(
        title = "Consultations",
        value = fmt_nombre(n_total),
        showcase = bs_icon("people-fill"),
        theme = "primary"
      ),
      value_box(
        title = "Coût total",
        value = fmt_devise(cout_total),
        showcase = bs_icon("cash-stack"),
        theme = value_box_theme(bg = "#184f95", fg = "white")
      ),
      value_box(
        title = "Rupture de stock",
        value = fmt_pct(taux_stockout),
        showcase = bs_icon("exclamation-triangle-fill"),
        theme = if (taux_stockout > 18) value_box_theme(bg = "#d03b3b", fg = "white")
                else value_box_theme(bg = "#0ca30c", fg = "white")
      ),
      value_box(
        title = "Assurance",
        value = fmt_pct(taux_assurance),
        showcase = bs_icon("shield-check"),
        theme = value_box_theme(bg = "#1baf7a", fg = "white")
      ),
      value_box(
        title = "Âge moyen",
        value = if (is.na(age_moyen)) "—" else paste(round(age_moyen, 1), "ans"),
        showcase = bs_icon("person-vcard"),
        theme = value_box_theme(bg = "#52514e", fg = "white")
      )
    )
  })

  ## ---- Tendance mensuelle ------------------------------------------
  output$plot_tendance <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(year_month)) %>%
      count(year_month) %>%
      mutate(texte = paste0(format(year_month, "%B %Y"), "\n", comma(n), " consultations"))

    p <- ggplot(d, aes(year_month, n, text = texte)) +
      geom_line(color = couleur_principale, linewidth = 1, group = 1) +
      geom_point(color = couleur_principale, size = 1.6) +
      scale_y_continuous(labels = comma) +
      labs(x = NULL, y = "Consultations") +
      theme_sante()
    style_plotly(p)
  })

  ## ---- Consultations par région (overview) --------------------------
  output$plot_region_overview <- renderPlotly({
    d <- filtered_df() %>%
      filter(region_display != "Non renseigné") %>%
      count(region_display) %>%
      mutate(region_display = fct_reorder(region_display, n),
             texte = paste0(region_display, "\n", comma(n), " consultations"))

    p <- ggplot(d, aes(n, region_display, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Consultations", y = NULL) +
      theme_sante()
    style_plotly(p)
  })

  ## ---- Diagnostics fréquents (overview) ------------------------------
  output$plot_diagnostic_overview <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(diagnosis)) %>%
      count(diagnosis) %>%
      mutate(pct = round(100 * n / sum(n), 1),
             diagnosis = fct_reorder(diagnosis, n),
             texte = paste0(diagnosis, "\n", comma(n), " cas (", pct, "%)"))

    p <- ggplot(d, aes(n, diagnosis, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Nombre de cas", y = NULL) +
      theme_sante()
    style_plotly(p)
  })

  ## ==================================================================
  ## Analyse régionale
  ## ==================================================================
  output$plot_region_volume <- renderPlotly({
    d <- filtered_df() %>%
      filter(region_display != "Non renseigné") %>%
      count(region_display) %>%
      mutate(region_display = fct_reorder(region_display, n),
             texte = paste0(region_display, "\n", comma(n), " consultations"))
    p <- ggplot(d, aes(n, region_display, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Consultations", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$plot_region_stockout <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(region)) %>%
      group_by(region) %>%
      summarise(taux = round(100 * mean(is_stockout), 1), n = n(), .groups = "drop") %>%
      mutate(
        region = fct_reorder(region, taux),
        moyenne = round(mean(rep(taux, n)), 1),
        est_critique = taux >= moyenne,
        texte = paste0(region, "\n", taux, "% de rupture (", comma(n), " consultations)")
      )
    p <- ggplot(d, aes(taux, region, fill = est_critique, text = texte)) +
      geom_col(width = 0.7) +
      scale_fill_manual(values = c("FALSE" = couleur_principale, "TRUE" = unname(palette_statut["critique"])),
                          labels = c("FALSE" = "Sous la moyenne", "TRUE" = "Au-dessus de la moyenne"), name = NULL) +
      scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Taux de rupture de stock", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$plot_region_insurance <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(region), !is.na(insurance_status)) %>%
      group_by(region) %>%
      summarise(taux = round(100 * mean(insurance_status == "Insured"), 1), n = n(), .groups = "drop") %>%
      mutate(region = fct_reorder(region, taux),
             texte = paste0(region, "\n", taux, "% assurés (", comma(n), " consultations)"))
    p <- ggplot(d, aes(taux, region, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Taux d'assurance", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$table_region <- renderDT({
    d <- filtered_df() %>%
      filter(!is.na(region)) %>%
      group_by(Région = region) %>%
      summarise(
        Consultations = n(),
        `Coût moyen (k FCFA)` = round(mean(treatment_cost, na.rm = TRUE), 1),
        `Taux rupture stock (%)` = round(100 * mean(is_stockout), 1),
        `Taux assurance (%)` = round(100 * mean(insurance_status == "Insured", na.rm = TRUE), 1),
        .groups = "drop"
      ) %>%
      arrange(desc(Consultations))
    datatable(d, rownames = FALSE, options = list(pageLength = 10, dom = "tip"), class = "stripe hover")
  })

  ## ==================================================================
  ## Pathologies
  ## ==================================================================
  output$plot_diag_freq <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(diagnosis)) %>%
      count(diagnosis) %>%
      mutate(diagnosis = fct_reorder(diagnosis, n),
             texte = paste0(diagnosis, "\n", comma(n), " cas"))
    p <- ggplot(d, aes(n, diagnosis, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Nombre de cas", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$plot_diag_cost <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(diagnosis), !is.na(treatment_cost)) %>%
      group_by(diagnosis) %>%
      summarise(cout = round(mean(treatment_cost), 1), .groups = "drop") %>%
      mutate(diagnosis = fct_reorder(diagnosis, cout),
             texte = paste0(diagnosis, "\n", cout, " k FCFA en moyenne"))
    p <- ggplot(d, aes(cout, diagnosis, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Coût moyen (k FCFA)", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$plot_diag_age <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(diagnosis), !is.na(patient_age)) %>%
      group_by(diagnosis) %>%
      summarise(age = round(mean(patient_age), 1), .groups = "drop") %>%
      mutate(diagnosis = fct_reorder(diagnosis, age),
             texte = paste0(diagnosis, "\nÂge moyen : ", age, " ans"))
    p <- ggplot(d, aes(age, diagnosis, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.7) +
      scale_x_continuous(expand = expansion(mult = c(0, 0.1))) +
      labs(x = "Âge moyen (années)", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$plot_pyramide <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(age_group), !is.na(gender)) %>%
      count(age_group, gender) %>%
      mutate(n_plot = if_else(gender == "Male", -n, n),
             texte = paste0(age_group, " · ", gender, "\n", comma(n), " consultations"))
    p <- ggplot(d, aes(age_group, n_plot, fill = gender, text = texte)) +
      geom_col(width = 0.7) +
      coord_flip() +
      scale_y_continuous(labels = function(x) comma(abs(x))) +
      scale_fill_manual(values = c("Female" = palette_categorielle[5], "Male" = palette_categorielle[1]), name = NULL) +
      labs(x = NULL, y = "Consultations") + theme_sante()
    style_plotly(p)
  })

  ## ==================================================================
  ## Finances & Assurance
  ## ==================================================================
  output$kpi_row_finances <- renderUI({
    d <- filtered_df()
    reste_non_assures <- d %>% filter(insurance_status == "Uninsured") %>% pull(out_of_pocket_cost) %>% sum(na.rm = TRUE)
    cout_moyen_assures    <- mean(d$treatment_cost[d$insurance_status == "Insured"], na.rm = TRUE)
    cout_moyen_non_assures <- mean(d$treatment_cost[d$insurance_status == "Uninsured"], na.rm = TRUE)

    layout_columns(
      col_widths = c(4, 4, 4),
      value_box(
        title = "Reste à charge (non-assurés)",
        value = fmt_devise(reste_non_assures),
        showcase = bs_icon("exclamation-diamond-fill"),
        theme = value_box_theme(bg = "#d03b3b", fg = "white")
      ),
      value_box(
        title = "Coût moyen — assurés",
        value = fmt_devise(cout_moyen_assures),
        showcase = bs_icon("shield-check"),
        theme = value_box_theme(bg = "#1baf7a", fg = "white")
      ),
      value_box(
        title = "Coût moyen — non-assurés",
        value = fmt_devise(cout_moyen_non_assures),
        showcase = bs_icon("wallet2"),
        theme = value_box_theme(bg = "#184f95", fg = "white")
      )
    )
  })

  output$plot_cout_assurance <- renderPlotly({
    d <- filtered_df() %>%
      filter(!is.na(treatment_cost), !is.na(insurance_status)) %>%
      group_by(insurance_status) %>%
      summarise(facture = round(mean(treatment_cost), 1),
                 reste_a_charge = round(mean(out_of_pocket_cost), 1), .groups = "drop") %>%
      pivot_longer(c(facture, reste_a_charge), names_to = "type", values_to = "valeur") %>%
      mutate(type = recode(type, facture = "Coût facturé (moyen)", reste_a_charge = "Reste à charge (moyen)"),
             texte = paste0(insurance_status, " · ", type, "\n", valeur, " k FCFA"))

    p <- ggplot(d, aes(insurance_status, valeur, fill = type, text = texte)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.65) +
      scale_fill_manual(values = palette_categorielle[c(1, 2)], name = NULL) +
      scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = NULL, y = "Milliers de FCFA") + theme_sante()
    style_plotly(p)
  })

  output$plot_cout_distribution <- renderPlotly({
    d <- filtered_df() %>% filter(!is.na(cost_category)) %>% count(cost_category) %>%
      mutate(texte = paste0(cost_category, "\n", comma(n), " consultations"))
    p <- ggplot(d, aes(cost_category, n, text = texte)) +
      geom_col(fill = couleur_principale, width = 0.6) +
      scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.1))) +
      labs(x = NULL, y = "Consultations") + theme_sante() +
      theme(axis.text.x = element_text(angle = 20, hjust = 1))
    style_plotly(p)
  })

  ## ==================================================================
  ## Qualité des données (statique — reflète tout le pipeline)
  ## ==================================================================
  output$kpi_row_qualite <- renderUI({
    n_brut <- nrow(df_raw)
    n_doublons <- sum(duplicated(df_raw))
    n_aberrants <- sum(df_raw$patient_age < 0 | df_raw$patient_age > 110, na.rm = TRUE) +
      sum(df_raw$treatment_cost < 0 | df_raw$treatment_cost > 60, na.rm = TRUE)
    n_categories_corrigees <- 13

    layout_columns(
      col_widths = c(3, 3, 3, 3),
      value_box(title = "Lignes brutes", value = fmt_nombre(n_brut), showcase = bs_icon("database")),
      value_box(title = "Doublons exacts supprimés", value = fmt_nombre(n_doublons),
                 showcase = bs_icon("files"), theme = value_box_theme(bg = "#fab219", fg = "#0b0b0b")),
      value_box(title = "Valeurs aberrantes corrigées", value = fmt_nombre(n_aberrants),
                 showcase = bs_icon("exclamation-triangle"), theme = value_box_theme(bg = "#fab219", fg = "#0b0b0b")),
      value_box(title = "Variantes de catégories harmonisées", value = fmt_nombre(n_categories_corrigees),
                 showcase = bs_icon("check2-circle"), theme = value_box_theme(bg = "#0ca30c", fg = "white"))
    )
  })

  output$plot_na_brut <- renderPlotly({
    d <- df_raw %>%
      mutate(across(where(is.character), ~ na_if(str_trim(.x), ""))) %>%
      summarise(across(everything(), ~ sum(is.na(.x)))) %>%
      pivot_longer(everything(), names_to = "colonne", values_to = "n_na") %>%
      filter(n_na > 0) %>%
      mutate(pct = round(100 * n_na / nrow(df_raw), 1),
             colonne = fct_reorder(colonne, n_na),
             texte = paste0(colonne, "\n", comma(n_na), " valeurs manquantes (", pct, "%)"))
    p <- ggplot(d, aes(n_na, colonne, text = texte)) +
      geom_col(fill = unname(palette_statut["alerte"]), width = 0.6) +
      scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.12))) +
      labs(x = "Valeurs manquantes", y = NULL) + theme_sante()
    style_plotly(p)
  })

  output$table_categories_corrigees <- renderDT({
    d <- tribble(
      ~Variable, ~`Variantes détectées (brut)`, ~`Valeur harmonisée`,
      "region", "LITTORAL, litoral", "Littoral",
      "region", "CENTER, centre, Ctr", "Centre",
      "region", "SW, sud ouest", "Sud-Ouest",
      "gender", "M, male", "Male",
      "gender", "F, female, Feminin", "Female",
      "patient_age", "< 0 ou > 110 ans", "Valeur manquante (NA)",
      "treatment_cost", "négatif ou > seuil (Q3 + 3×IQR)", "Valeur manquante (NA)",
      "consultation_date", "format DD/MM/YYYY", "Format ISO YYYY-MM-DD"
    )
    datatable(d, rownames = FALSE, options = list(pageLength = 8, dom = "tip"), class = "stripe hover")
  })

  ## ==================================================================
  ## Explorateur de données
  ## ==================================================================
  output$table_explorateur <- renderDT({
    d <- filtered_df() %>%
      select(patient_id, consultation_date, region, district, facility_name,
              patient_age, gender, diagnosis, treatment_cost, medication_available,
              consultation_type, insurance_status) %>%
      arrange(desc(consultation_date))
    datatable(d, rownames = FALSE, filter = "top",
               options = list(pageLength = 15, scrollX = TRUE), class = "stripe hover")
  })

  output$telecharger_donnees <- downloadHandler(
    filename = function() paste0("consultations_filtrees_", Sys.Date(), ".csv"),
    content = function(file) {
      readr::write_csv(filtered_df(), file)
    }
  )
}

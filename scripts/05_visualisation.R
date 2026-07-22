## ============================================================
## 05_visualisation.R
## Étape 6 : Visualisation -> traduire les résultats business
## en graphiques clairs, pour des humains, pas juste des tables.
## Charte graphique "santé" validée (contraste + daltonisme).
## ============================================================

source("scripts/00_setup.R")
df <- read_rds("data/clean/dataset_transformed.rds")
biz <- read_rds("outputs/business/resultats_business.rds")

dir.create(path_fig, showWarnings = FALSE, recursive = TRUE)
save_fig <- function(plot, name, width = 8, height = 5) {
  ggsave(file.path(path_fig, paste0(name, ".png")), plot,
         width = width, height = height, dpi = 150, bg = surface_col)
}

## ---- 1. Consultations par région (une seule série -> une seule teinte) ----
p1 <- biz$q1_region %>%
  filter(region_display != "Non renseigné") %>%
  mutate(region_display = fct_reorder(region_display, n_consultations)) %>%
  ggplot(aes(n_consultations, region_display)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = comma(n_consultations)), hjust = -0.15, size = 3.3, color = ink_secondaire) +
  scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Volume de consultations par région",
       subtitle = "Nombre total de consultations enregistrées",
       x = "Nombre de consultations", y = NULL) +
  theme_sante()
save_fig(p1, "01_consultations_par_region")

## ---- 2. Tendance mensuelle des consultations (une série -> ligne bleue) ----
p2 <- biz$q1_tendance_mensuelle %>%
  ggplot(aes(year_month, n_consultations)) +
  geom_line(color = couleur_principale, linewidth = 1) +
  geom_point(color = couleur_principale, size = 2) +
  scale_y_continuous(labels = comma) +
  scale_x_date(date_labels = "%b %Y", date_breaks = "2 months") +
  labs(title = "Évolution mensuelle des consultations",
       subtitle = "Tendance de fréquentation des centres de santé",
       x = NULL, y = "Nombre de consultations") +
  theme_sante() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
save_fig(p2, "02_tendance_mensuelle")

## ---- 3. Pathologies les plus fréquentes ----
p3 <- biz$q2_diagnostic_global %>%
  mutate(diagnosis = fct_reorder(diagnosis, n)) %>%
  ggplot(aes(n, diagnosis)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = paste0(comma(n), " (", pct, "%)")),
            hjust = -0.05, size = 3.2, color = ink_secondaire) +
  scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.22))) +
  labs(title = "Pathologies les plus fréquentes",
       subtitle = "Nombre de cas diagnostiqués, toutes régions confondues",
       x = "Nombre de cas", y = NULL) +
  theme_sante()
save_fig(p3, "03_diagnostics_frequents")

## ---- 4. Coût moyen de traitement par pathologie ----
p4 <- biz$q3_cout_diagnostic %>%
  mutate(diagnosis = fct_reorder(diagnosis, cout_moyen)) %>%
  ggplot(aes(cout_moyen, diagnosis)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = comma(cout_moyen)), hjust = -0.15, size = 3.2, color = ink_secondaire) +
  scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Coût moyen de traitement par pathologie",
       subtitle = "En milliers de FCFA",
       x = "Coût moyen (milliers de FCFA)", y = NULL) +
  theme_sante()
save_fig(p4, "04_cout_par_diagnostic")

## ---- 5. Reste à charge : assurés vs non-assurés (2 catégories) ----
p5 <- biz$q3_cout_assurance %>%
  pivot_longer(c(cout_moyen_facture, reste_a_charge_moyen),
               names_to = "type_cout", values_to = "valeur") %>%
  mutate(type_cout = recode(type_cout,
                              cout_moyen_facture = "Coût facturé (moyen)",
                              reste_a_charge_moyen = "Reste à charge (moyen)")) %>%
  ggplot(aes(insurance_status, valeur, fill = type_cout)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.65) +
  geom_text(aes(label = comma(valeur)), position = position_dodge(width = 0.75),
            vjust = -0.4, size = 3.2, color = ink_secondaire) +
  scale_fill_manual(values = palette_categorielle[c(1, 2)]) +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Reste à charge selon le statut d'assurance",
       subtitle = "Coût facturé vs. montant réellement supporté par le patient (milliers de FCFA)",
       x = NULL, y = "Milliers de FCFA", fill = NULL) +
  theme_sante()
save_fig(p5, "05_reste_a_charge_assurance")

## ---- 6. Taux de rupture de stock par région ----
p6 <- biz$q4_stockout_region %>%
  filter(!is.na(region)) %>%
  mutate(
    region = fct_reorder(region, taux_stockout),
    est_critique = taux_stockout >= biz$q4_stockout_global$taux_stockout
  ) %>%
  ggplot(aes(taux_stockout, region, fill = est_critique)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = paste0(taux_stockout, "%")), hjust = -0.15, size = 3.2, color = ink_secondaire) +
  scale_fill_manual(values = c("FALSE" = couleur_principale, "TRUE" = unname(palette_statut["critique"])),
                     labels = c("FALSE" = "Sous la moyenne", "TRUE" = "Au-dessus de la moyenne"),
                     name = NULL) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Taux de rupture de stock de médicaments par région",
       subtitle = paste0("Moyenne nationale : ", biz$q4_stockout_global$taux_stockout, "%"),
       x = "Taux de rupture de stock", y = NULL) +
  theme_sante()
save_fig(p6, "06_rupture_stock_region")

## ---- 7. Taux de couverture d'assurance par région ----
p7 <- biz$q5_assurance_region %>%
  mutate(region = fct_reorder(region, taux_assures)) %>%
  ggplot(aes(taux_assures, region)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = paste0(taux_assures, "%")), hjust = -0.15, size = 3.2, color = ink_secondaire) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Taux de couverture d'assurance par région",
       subtitle = "Part des consultations couvertes par une assurance santé",
       x = "Taux d'assurance", y = NULL) +
  theme_sante()
save_fig(p7, "07_assurance_par_region")

## ---- 8. Profil démographique : âge moyen par pathologie ----
p8 <- biz$q6_profil_diagnostic %>%
  mutate(diagnosis = fct_reorder(diagnosis, age_moyen)) %>%
  ggplot(aes(age_moyen, diagnosis)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = age_moyen), hjust = -0.15, size = 3.2, color = ink_secondaire) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Âge moyen des patients par pathologie",
       subtitle = "En années",
       x = "Âge moyen (années)", y = NULL) +
  theme_sante()
save_fig(p8, "08_age_moyen_par_diagnostic")

## ---- 9. Répartition par tranche d'âge et genre (pyramide) ----
p9_data <- df %>%
  filter(!is.na(age_group), !is.na(gender)) %>%
  count(age_group, gender) %>%
  mutate(n_plot = if_else(gender == "Male", -n, n))

p9 <- p9_data %>%
  ggplot(aes(age_group, n_plot, fill = gender)) +
  geom_col(width = 0.7) +
  coord_flip() +
  scale_y_continuous(labels = function(x) comma(abs(x))) +
  scale_fill_manual(values = c("Female" = palette_categorielle[5], "Male" = palette_categorielle[1]),
                     name = NULL) +
  labs(title = "Pyramide des âges par genre",
       subtitle = "Répartition des consultations (hommes à gauche, femmes à droite)",
       x = NULL, y = "Nombre de consultations") +
  theme_sante()
save_fig(p9, "09_pyramide_ages_genre")

## ---- 10. Type de consultation ----
p10 <- biz$q7_type_consultation %>%
  mutate(consultation_type = fct_reorder(consultation_type, n)) %>%
  ggplot(aes(n, consultation_type)) +
  geom_col(fill = couleur_principale, width = 0.7) +
  geom_text(aes(label = paste0(comma(n), " (", pct, "%)")),
            hjust = -0.05, size = 3.2, color = ink_secondaire) +
  scale_x_continuous(labels = comma, expand = expansion(mult = c(0, 0.22))) +
  labs(title = "Répartition des consultations par type",
       subtitle = "Volume global toutes régions confondues",
       x = "Nombre de consultations", y = NULL) +
  theme_sante()
save_fig(p10, "10_type_consultation")

cat("Graphiques enregistrés dans", path_fig, "\n")

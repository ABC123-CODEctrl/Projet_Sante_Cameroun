## ============================================================
## 04_analyse_business.R
## Étape 5 : Analyse business -> répondre à des questions métier
## concrètes pour un programme de santé publique.
## ============================================================

source("scripts/00_setup.R")
df <- read_rds("data/clean/dataset_transformed.rds")

## ------------------------------------------------------------------
## Q1. Quel est le volume de consultations par région, et comment
##     se répartissent-elles dans le temps ?
## ------------------------------------------------------------------
q1_region <- df %>%
  count(region_display, name = "n_consultations") %>%
  mutate(pct = round(100 * n_consultations / sum(n_consultations), 1)) %>%
  arrange(desc(n_consultations))

q1_tendance_mensuelle <- df %>%
  filter(!is.na(year_month)) %>%
  count(year_month, name = "n_consultations")

## ------------------------------------------------------------------
## Q2. Quelles sont les pathologies les plus fréquentes, globalement
##     et par région ? (aide à prioriser les campagnes de prévention)
## ------------------------------------------------------------------
q2_diagnostic_global <- df %>%
  filter(!is.na(diagnosis)) %>%
  count(diagnosis, name = "n") %>%
  mutate(pct = round(100 * n / sum(n), 1)) %>%
  arrange(desc(n))

q2_diagnostic_region <- df %>%
  filter(!is.na(diagnosis), !is.na(region)) %>%
  count(region, diagnosis) %>%
  group_by(region) %>%
  mutate(pct_region = round(100 * n / sum(n), 1)) %>%
  slice_max(n, n = 1) %>%
  ungroup() %>%
  arrange(desc(n)) %>%
  rename(diagnostic_principal = diagnosis, n_cas = n)

## ------------------------------------------------------------------
## Q3. Quel est le coût moyen de traitement par pathologie et par
##     statut d'assurance ? Quel est le poids financier réel supporté
##     par les patients non assurés ?
## ------------------------------------------------------------------
q3_cout_diagnostic <- df %>%
  filter(!is.na(treatment_cost), !is.na(diagnosis)) %>%
  group_by(diagnosis) %>%
  summarise(
    cout_moyen = round(mean(treatment_cost), 1),
    cout_median = round(median(treatment_cost), 1),
    n = n(),
    .groups = "drop"
  ) %>%
  arrange(desc(cout_moyen))

q3_cout_assurance <- df %>%
  filter(!is.na(treatment_cost), !is.na(insurance_status)) %>%
  group_by(insurance_status) %>%
  summarise(
    cout_moyen_facture   = round(mean(treatment_cost), 1),
    reste_a_charge_moyen = round(mean(out_of_pocket_cost), 1),
    n = n(),
    .groups = "drop"
  )

q3_poids_financier_non_assures <- df %>%
  filter(!is.na(out_of_pocket_cost), insurance_status == "Uninsured") %>%
  summarise(total_reste_a_charge = sum(out_of_pocket_cost)) %>%
  pull(total_reste_a_charge)

## ------------------------------------------------------------------
## Q4. Quel est le taux de rupture de stock de médicaments, et
##     quels sont les centres/régions les plus touchés ?
##     (indicateur critique de gestion de la chaîne d'approvisionnement)
## ------------------------------------------------------------------
q4_stockout_global <- df %>%
  summarise(
    taux_stockout = round(100 * mean(is_stockout), 1),
    n_stockout = sum(is_stockout),
    n_total = n()
  )

q4_stockout_region <- df %>%
  filter(!is.na(region)) %>%
  group_by(region) %>%
  summarise(taux_stockout = round(100 * mean(is_stockout), 1), n = n(), .groups = "drop") %>%
  arrange(desc(taux_stockout))

q4_stockout_facility <- df %>%
  group_by(facility_name) %>%
  summarise(taux_stockout = round(100 * mean(is_stockout), 1), n = n(), .groups = "drop") %>%
  filter(n >= 30) %>%
  arrange(desc(taux_stockout)) %>%
  slice_head(n = 10)

## ------------------------------------------------------------------
## Q5. Quelle est la couverture d'assurance par région ?
##     (aide à cibler les campagnes d'extension de la couverture santé)
## ------------------------------------------------------------------
q5_assurance_region <- df %>%
  filter(!is.na(region), !is.na(insurance_status)) %>%
  group_by(region) %>%
  summarise(taux_assures = round(100 * mean(insurance_status == "Insured"), 1),
             n = n(), .groups = "drop") %>%
  arrange(taux_assures)

## ------------------------------------------------------------------
## Q6. Quel est le profil démographique (âge / genre) par pathologie ?
##     (aide à cibler les campagnes de prévention par population)
## ------------------------------------------------------------------
q6_profil_diagnostic <- df %>%
  filter(!is.na(diagnosis), !is.na(patient_age)) %>%
  group_by(diagnosis) %>%
  summarise(
    age_moyen = round(mean(patient_age), 1),
    pct_femmes = round(100 * mean(gender == "Female", na.rm = TRUE), 1),
    n = n(),
    .groups = "drop"
  ) %>%
  arrange(desc(n))

## ------------------------------------------------------------------
## Q7. Comment se répartissent les types de consultation, et quelle
##     est la part des urgences ? (charge de travail des centres)
## ------------------------------------------------------------------
q7_type_consultation <- df %>%
  count(consultation_type, name = "n") %>%
  mutate(pct = round(100 * n / sum(n), 1)) %>%
  arrange(desc(n))

q7_urgences_region <- df %>%
  filter(!is.na(region)) %>%
  group_by(region) %>%
  summarise(taux_urgence = round(100 * mean(is_emergency), 1), n = n(), .groups = "drop") %>%
  arrange(desc(taux_urgence))

## ------------------------------------------------------------------
## Sauvegarde de toutes les tables business pour le dashboard / rapport
## ------------------------------------------------------------------
dir.create("outputs/business", showWarnings = FALSE, recursive = TRUE)
resultats_business <- list(
  q1_region                     = q1_region,
  q1_tendance_mensuelle          = q1_tendance_mensuelle,
  q2_diagnostic_global           = q2_diagnostic_global,
  q2_diagnostic_region            = q2_diagnostic_region,
  q3_cout_diagnostic              = q3_cout_diagnostic,
  q3_cout_assurance               = q3_cout_assurance,
  q3_poids_financier_non_assures  = q3_poids_financier_non_assures,
  q4_stockout_global               = q4_stockout_global,
  q4_stockout_region               = q4_stockout_region,
  q4_stockout_facility             = q4_stockout_facility,
  q5_assurance_region              = q5_assurance_region,
  q6_profil_diagnostic             = q6_profil_diagnostic,
  q7_type_consultation             = q7_type_consultation,
  q7_urgences_region                = q7_urgences_region
)
write_rds(resultats_business, "outputs/business/resultats_business.rds")

cat("=== Synthèse analyse business ===\n\n")
cat("Région la plus active :", as.character(q1_region$region_display[1]), "(", q1_region$n_consultations[1], "consultations )\n")
cat("Pathologie la plus fréquente :", q2_diagnostic_global$diagnosis[1],
    "(", q2_diagnostic_global$pct[1], "% des cas )\n")
cat("Taux global de rupture de stock :", q4_stockout_global$taux_stockout, "%\n")
cat("Région avec le taux d'assurance le plus faible :", q5_assurance_region$region[1],
    "(", q5_assurance_region$taux_assures[1], "% )\n")
cat("Reste à charge total supporté par les non-assurés :",
    format(round(q3_poids_financier_non_assures), big.mark = " "), "(milliers de FCFA)\n")
cat("\nToutes les tables sont sauvegardées dans outputs/business/resultats_business.rds\n")

## ============================================================
## 06_stats_descriptives.R
## Étape 7 : Statistiques descriptives -> résumer les données :
## moyenne, médiane, variance, distribution, comprendre les tendances.
## ============================================================

source("scripts/00_setup.R")
df <- read_rds("data/clean/dataset_transformed.rds")

## ---- 1. Statistiques descriptives : âge des patients --------------
stats_age <- df %>%
  filter(!is.na(patient_age)) %>%
  summarise(
    n            = n(),
    moyenne      = round(mean(patient_age), 1),
    mediane      = median(patient_age),
    ecart_type   = round(sd(patient_age), 1),
    variance     = round(var(patient_age), 1),
    min          = min(patient_age),
    max          = max(patient_age),
    q1           = quantile(patient_age, 0.25),
    q3           = quantile(patient_age, 0.75)
  )

## ---- 2. Statistiques descriptives : coût du traitement ------------
stats_cout <- df %>%
  filter(!is.na(treatment_cost)) %>%
  summarise(
    n            = n(),
    moyenne      = round(mean(treatment_cost), 1),
    mediane      = round(median(treatment_cost), 1),
    ecart_type   = round(sd(treatment_cost), 1),
    variance     = round(var(treatment_cost), 1),
    min          = round(min(treatment_cost), 1),
    max          = round(max(treatment_cost), 1),
    q1           = round(quantile(treatment_cost, 0.25), 1),
    q3           = round(quantile(treatment_cost, 0.75), 1)
  )

## ---- 3. Coût du traitement par pathologie (dispersion complète) ----
stats_cout_par_diagnostic <- df %>%
  filter(!is.na(treatment_cost), !is.na(diagnosis)) %>%
  group_by(diagnosis) %>%
  summarise(
    n          = n(),
    moyenne    = round(mean(treatment_cost), 1),
    mediane    = round(median(treatment_cost), 1),
    ecart_type = round(sd(treatment_cost), 1),
    min        = round(min(treatment_cost), 1),
    max        = round(max(treatment_cost), 1),
    .groups = "drop"
  ) %>%
  arrange(desc(moyenne))

## ---- 4. Distribution des variables catégorielles (fréquences) ------
distribution_categorielle <- function(data, var) {
  data %>%
    count({{ var }}, name = "n") %>%
    mutate(pct = round(100 * n / sum(n), 1)) %>%
    arrange(desc(n))
}

dist_region      <- distribution_categorielle(df, region_display)
dist_gender       <- distribution_categorielle(df, gender_display)
dist_diagnosis    <- distribution_categorielle(df, diagnosis_display)
dist_consult_type <- distribution_categorielle(df, consultation_type)
dist_insurance     <- distribution_categorielle(df, insurance_status_display)
dist_medication     <- distribution_categorielle(df, medication_available)
dist_age_group       <- df %>% filter(!is.na(age_group)) %>% distribution_categorielle(age_group)

## ---- 5. Corrélation âge / coût du traitement -----------------------
correlation_age_cout <- df %>%
  filter(!is.na(patient_age), !is.na(treatment_cost)) %>%
  summarise(correlation = round(cor(patient_age, treatment_cost), 3))

## ---- 6. Test statistique : le coût diffère-t-il selon l'assurance ? -
## Test de Wilcoxon (non paramétrique, adapté à une distribution asymétrique)
test_cout_assurance <- df %>% filter(!is.na(treatment_cost), !is.na(insurance_status))
wilcox_result <- wilcox.test(treatment_cost ~ insurance_status, data = test_cout_assurance)

## ---- Sauvegarde -----------------------------------------------------
stats_descriptives <- list(
  stats_age                  = stats_age,
  stats_cout                  = stats_cout,
  stats_cout_par_diagnostic    = stats_cout_par_diagnostic,
  dist_region                  = dist_region,
  dist_gender                   = dist_gender,
  dist_diagnosis                 = dist_diagnosis,
  dist_consult_type               = dist_consult_type,
  dist_insurance                   = dist_insurance,
  dist_medication                   = dist_medication,
  dist_age_group                     = dist_age_group,
  correlation_age_cout                = correlation_age_cout,
  wilcox_p_value                       = round(wilcox_result$p.value, 4)
)
write_rds(stats_descriptives, "outputs/business/stats_descriptives.rds")

cat("=== Statistiques descriptives : âge ===\n")
print(stats_age)
cat("\n=== Statistiques descriptives : coût du traitement ===\n")
print(stats_cout)
cat("\n=== Corrélation âge / coût :", correlation_age_cout$correlation, "===\n")
cat("=== Test de Wilcoxon (coût ~ assurance), p-value :", round(wilcox_result$p.value, 4), "===\n")
if (wilcox_result$p.value < 0.05) {
  cat("=> Différence statistiquement significative entre assurés et non-assurés.\n")
} else {
  cat("=> Pas de différence statistiquement significative détectée.\n")
}
cat("\nStatistiques descriptives sauvegardées dans outputs/business/stats_descriptives.rds\n")

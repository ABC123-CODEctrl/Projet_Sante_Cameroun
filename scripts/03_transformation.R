## ============================================================
## 03_transformation.R
## Étape 4 : Transformation -> créer de nouvelles variables,
##           préparer le dataset pour l'analyse business.
## ============================================================

source("scripts/00_setup.R")
df <- read_rds(path_clean)

df <- df %>%
  mutate(
    ## --- Temporel ---
    year_month   = floor_date(consultation_date, "month"),
    year         = year(consultation_date),
    month_num    = month(consultation_date),
    month        = factor(month_num,
                            levels = 1:12,
                            labels = c("Janv","Fév","Mars","Avr","Mai","Juin",
                                       "Juil","Août","Sept","Oct","Nov","Déc"),
                            ordered = TRUE),
    dow_num      = wday(consultation_date),
    day_of_week  = factor(dow_num,
                            levels = 1:7,
                            labels = c("Dim","Lun","Mar","Mer","Jeu","Ven","Sam"),
                            ordered = TRUE),

    ## --- Tranches d'âge : lecture santé publique classique ---
    age_group = case_when(
      is.na(patient_age)        ~ NA_character_,
      patient_age < 5           ~ "0-4 ans (petite enfance)",
      patient_age < 15          ~ "5-14 ans (enfance)",
      patient_age < 25          ~ "15-24 ans (jeunes)",
      patient_age < 45          ~ "25-44 ans (adultes)",
      patient_age < 65          ~ "45-64 ans (âge mûr)",
      TRUE                       ~ "65 ans et + (seniors)"
    ),
    age_group = factor(age_group, levels = c(
      "0-4 ans (petite enfance)", "5-14 ans (enfance)", "15-24 ans (jeunes)",
      "25-44 ans (adultes)", "45-64 ans (âge mûr)", "65 ans et + (seniors)"
    )),

    ## --- Catégorie de coût (pour lecture business rapide) ---
    cost_category = case_when(
      is.na(treatment_cost)      ~ NA_character_,
      treatment_cost < 10        ~ "Faible (< 10 000 FCFA)",
      treatment_cost < 25        ~ "Modéré (10 000 - 25 000 FCFA)",
      treatment_cost < 40        ~ "Élevé (25 000 - 40 000 FCFA)",
      TRUE                        ~ "Très élevé (> 40 000 FCFA)"
    ),
    cost_category = factor(cost_category, levels = c(
      "Faible (< 10 000 FCFA)", "Modéré (10 000 - 25 000 FCFA)",
      "Élevé (25 000 - 40 000 FCFA)", "Très élevé (> 40 000 FCFA)"
    )),

    ## --- Indicateurs binaires utiles au dashboard ---
    is_stockout   = medication_available == "Stockout",
    is_uninsured  = insurance_status == "Uninsured",
    is_emergency  = consultation_type == "Emergency",

    ## --- Reste à charge estimé : un non-assuré paie 100% du coût,
    ##     un assuré est supposé couvert à 70% (hypothèse ministérielle standard) ---
    out_of_pocket_cost = if_else(insurance_status == "Insured",
                                   treatment_cost * 0.30,
                                   treatment_cost)
  )

## NB : treatment_cost est exprimé en milliers de FCFA dans ce jeu de données simulé
## (ordre de grandeur cohérent avec une consultation de santé publique au Cameroun).

write_rds(df, "data/clean/dataset_transformed.rds")
write_csv(df, "data/clean/dataset_transformed.csv")

df <- df %>% select(-month_num, -dow_num)

cat("Variables ajoutées : year_month, year, month, day_of_week, age_group,\n")
cat("cost_category, is_stockout, is_uninsured, is_emergency, out_of_pocket_cost\n")
cat("Dataset transformé sauvegardé (", nrow(df), "lignes,", ncol(df), "colonnes ).\n")

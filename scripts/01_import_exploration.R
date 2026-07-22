## ============================================================
## 01_import_exploration.R
## Étape 1 : Import       -> charger les données brutes
## Étape 2 : Exploration  -> comprendre les données avant d'agir
## ============================================================

source("scripts/00_setup.R")

## ---- 1. IMPORT --------------------------------------------------
df_raw <- read_csv(path_raw, show_col_types = FALSE, locale = locale(encoding = "UTF-8"))

cat("Dimensions du dataset brut :", nrow(df_raw), "lignes x", ncol(df_raw), "colonnes\n\n")

## ---- 2. EXPLORATION ----------------------------------------------

glimpse(df_raw)

cat("\n--- Aperçu des 5 premières lignes ---\n")
print(head(df_raw, 5))

cat("\n--- Résumé statistique brut ---\n")
print(summary(df_raw))

## Valeurs manquantes par colonne (NA techniques + chaînes vides considérées manquantes)
cat("\n--- Valeurs manquantes par colonne ---\n")
na_summary <- df_raw %>%
  mutate(across(where(is.character), ~ na_if(str_trim(.x), ""))) %>%
  summarise(across(everything(), ~ sum(is.na(.x)))) %>%
  pivot_longer(everything(), names_to = "colonne", values_to = "n_manquants") %>%
  mutate(pct_manquants = round(100 * n_manquants / nrow(df_raw), 1)) %>%
  arrange(desc(n_manquants))
print(na_summary)

## Doublons exacts (lignes strictement identiques)
n_doublons_exacts <- sum(duplicated(df_raw))
cat("\nDoublons exacts (lignes identiques) :", n_doublons_exacts, "\n")

## Identifiants patients dupliqués (plusieurs consultations possibles, à vérifier)
n_id_dupliques <- df_raw %>% count(patient_id) %>% filter(n > 1) %>% nrow()
cat("Patient_id apparaissant plus d'une fois :", n_id_dupliques, "\n")

## Catégories incohérentes : on liste les valeurs uniques des variables catégorielles
cat("\n--- Modalités observées : region ---\n")
print(sort(unique(df_raw$region)))

cat("\n--- Modalités observées : gender ---\n")
print(sort(unique(df_raw$gender)))

cat("\n--- Modalités observées : diagnosis ---\n")
print(sort(unique(df_raw$diagnosis)))

cat("\n--- Modalités observées : consultation_type ---\n")
print(sort(unique(df_raw$consultation_type)))

cat("\n--- Modalités observées : insurance_status ---\n")
print(sort(unique(df_raw$insurance_status)))

cat("\n--- Modalités observées : medication_available ---\n")
print(sort(unique(df_raw$medication_available)))

## Formats de date : certaines lignes sont en DD/MM/YYYY au lieu de YYYY-MM-DD
cat("\n--- Exemples de formats de date hétérogènes ---\n")
print(df_raw %>% filter(str_detect(consultation_date, "/")) %>% slice_head(n = 5) %>% pull(consultation_date))

## Valeurs aberrantes numériques
cat("\n--- Âges suspects (<0 ans ou >100 ans) ---\n")
print(df_raw %>% filter(patient_age < 0 | patient_age > 100) %>% count(patient_age))

cat("\n--- Coûts de traitement suspects (négatifs ou extrêmes) ---\n")
print(df_raw %>% filter(treatment_cost < 0 | treatment_cost > 1000) %>% count(treatment_cost) %>% arrange(desc(treatment_cost)))

cat("\n=> Constat : le dataset contient des valeurs manquantes, des doublons, des catégories\n")
cat("   incohérentes (variantes de casse / abréviations / fautes), des formats de date\n")
cat("   hétérogènes et des valeurs aberrantes. Voir 02_data_cleaning.R pour le traitement.\n")

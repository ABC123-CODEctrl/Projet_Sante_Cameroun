## ============================================================
## 02_data_cleaning.R
## Étape 3 : Data cleaning -> NA, doublons, fautes, types, incohérences
## Objectif : produire un dataset fiable, documenté et reproductible
## ============================================================

source("scripts/00_setup.R")
df_raw <- read_csv(path_raw, show_col_types = FALSE, locale = locale(encoding = "UTF-8"))

n_start <- nrow(df_raw)

## ---- 1. Nettoyage structurel de base ------------------------------
df <- df_raw %>%
  janitor::clean_names() %>%
  mutate(across(where(is.character), str_trim))

## ---- 2. Suppression des doublons exacts ----------------------------
n_dup_exact <- sum(duplicated(df))
df <- df %>% distinct()
cat("Doublons exacts supprimés :", n_dup_exact, "\n")

## ---- 3. Uniformisation des dates -----------------------------------
## Le dataset mélange deux formats : "YYYY-MM-DD" et "DD/MM/YYYY".
## lubridate::parse_date_time essaie les formats dans l'ordre indiqué.
df <- df %>%
  mutate(consultation_date = parse_date_time(
    consultation_date, orders = c("ymd", "dmy")
  ) %>% as_date())

n_date_na <- sum(is.na(df$consultation_date))
cat("Dates non interprétables après parsing :", n_date_na, "\n")

## ---- 4. Uniformisation des variables catégorielles -----------------

## 4.1 Région : on ramène toutes les variantes vers les 10 régions officielles
##     du Cameroun. Les fautes viennent d'abréviations, de casse ou de saisie FR/EN.
region_map <- c(
  "center"     = "Centre",
  "centre"     = "Centre",
  "ctr"        = "Centre",
  "litoral"    = "Littoral",
  "littoral"   = "Littoral",
  "sud ouest"  = "Sud-Ouest",
  "sud-ouest"  = "Sud-Ouest",
  "sw"         = "Sud-Ouest",
  "adamaoua"        = "Adamaoua",
  "est"             = "Est",
  "extreme-nord"    = "Extrême-Nord",
  "extrême-nord"    = "Extrême-Nord",
  "nord"            = "Nord",
  "nord-ouest"      = "Nord-Ouest",
  "ouest"           = "Ouest",
  "sud"             = "Sud"
)

df <- df %>%
  mutate(
    region_clean_key = tolower(region) %>% str_replace_all("é|è|ê", "e"),
    region = unname(region_map[tolower(region) %>% str_replace_all("é|è|ê", "e")])
  ) %>%
  select(-region_clean_key)

## 4.2 Genre : on ramène toutes les variantes vers Male / Female
gender_map <- c(
  "f" = "Female", "female" = "Female", "feminin" = "Female", "féminin" = "Female",
  "m" = "Male",   "male"   = "Male",   "masculin" = "Male"
)
df <- df %>%
  mutate(gender = unname(gender_map[tolower(gender)]))

## 4.3 Diagnostic, type de consultation, assurance, disponibilité médicament :
##     aucune faute de frappe détectée à l'exploration -> on uniformise juste la casse/espaces
df <- df %>%
  mutate(
    diagnosis            = str_to_title(diagnosis),
    consultation_type     = str_to_title(consultation_type),
    insurance_status      = str_to_title(insurance_status),
    medication_available  = str_to_title(medication_available)
  )

## ---- 5. Traitement des valeurs aberrantes ---------------------------

## 5.1 Âge : un âge < 0 ou > 110 ans est cliniquement impossible -> mis à NA + flag
df <- df %>%
  mutate(
    age_outlier = patient_age < 0 | patient_age > 110,
    patient_age = if_else(age_outlier, NA_real_, patient_age)
  )
cat("Âges aberrants mis à NA :", sum(df$age_outlier, na.rm = TRUE), "\n")

## 5.2 Coût du traitement : un coût négatif est impossible ; un coût extrême
##     (ex: 50000, 9999 alors que 95% des coûts sont < 40) est une erreur de saisie.
##     Seuil retenu : borne haute = Q3 + 3*IQR (règle robuste), borne basse = 0.
cost_q1  <- quantile(df$treatment_cost, 0.25, na.rm = TRUE)
cost_q3  <- quantile(df$treatment_cost, 0.75, na.rm = TRUE)
cost_iqr <- cost_q3 - cost_q1
cost_high <- cost_q3 + 3 * cost_iqr

df <- df %>%
  mutate(
    cost_outlier   = treatment_cost < 0 | treatment_cost > cost_high,
    treatment_cost = if_else(cost_outlier, NA_real_, treatment_cost)
  )
cat("Coûts aberrants mis à NA (seuil haut =", round(cost_high, 1), "):",
    sum(df$cost_outlier, na.rm = TRUE), "\n")

## ---- 6. Valeurs manquantes : politique explicite --------------------
## On NE supprime PAS les lignes avec NA (perte d'information trop importante,
## ~5 à 8% par variable). On garde les NA tels quels pour les calculs numériques
## (moyenne, médiane...) et on crée des versions "affichage" avec la catégorie
## explicite "Non renseigné" pour les graphiques / tableaux de comptage.
df <- df %>%
  mutate(
    region_display            = fct_na_value_to_level(factor(region), level = "Non renseigné"),
    gender_display             = fct_na_value_to_level(factor(gender), level = "Non renseigné"),
    diagnosis_display          = fct_na_value_to_level(factor(diagnosis), level = "Non renseigné"),
    insurance_status_display   = fct_na_value_to_level(factor(insurance_status), level = "Non renseigné")
  )

## ---- 7. Vérification finale -----------------------------------------
cat("\n--- Modalités région après nettoyage ---\n")
print(sort(unique(df$region)))
cat("\n--- Modalités genre après nettoyage ---\n")
print(sort(unique(df$gender)))

cat("\n--- Résumé des valeurs manquantes après nettoyage ---\n")
print(
  df %>%
    summarise(across(c(region, gender, diagnosis, treatment_cost, insurance_status, patient_age),
                      ~ sum(is.na(.x)))) %>%
    pivot_longer(everything(), names_to = "colonne", values_to = "n_na")
)

cat("\nLignes de départ :", n_start, "| Lignes après nettoyage :", nrow(df), "\n")

## ---- 8. Sauvegarde ----------------------------------------------------
dir.create("data/clean", showWarnings = FALSE, recursive = TRUE)
write_rds(df, path_clean)
write_csv(df, path_clean_csv)

cat("\nDataset nettoyé sauvegardé dans", path_clean, "et", path_clean_csv, "\n")

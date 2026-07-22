# 🏥 Observatoire Santé Cameroun

**Analyse de données de santé publique en R — du dataset brut au dashboard interactif.**

Projet complet d'analyste de données appliqué à un cas de santé publique en Afrique
subsaharienne francophone : des consultations enregistrées dans des centres de santé au
Cameroun, avec un dataset **volontairement sale** (valeurs manquantes, doublons, catégories
incohérentes, dates hétérogènes, valeurs aberrantes), nettoyé et transformé pour produire une
analyse business, un rapport et un dashboard Shiny prêts pour la décision.

<p>
  <img alt="R" src="https://img.shields.io/badge/R-4.6-276DC3?logo=r&logoColor=white">
  <img alt="Shiny" src="https://img.shields.io/badge/Shiny-dashboard-0B6BFF?logo=rstudio&logoColor=white">
  <img alt="tidyverse" src="https://img.shields.io/badge/tidyverse-data%20wrangling-1a5276">
  <img alt="status" src="https://img.shields.io/badge/statut-terminé-2ca02c">
</p>

## 📋 Sommaire

- [Contexte](#-contexte)
- [Données](#-données)
- [Workflow](#-workflow-danalyste)
- [Qualité des données](#-qualité-des-données--de-sale-à-fiable)
- [Résultats clés](#-résultats-clés)
- [Dashboard](#️-dashboard-interactif)
- [Rapport](#-rapport-final)
- [Stack technique](#️-stack-technique)
- [Structure du projet](#-structure-du-projet)
- [Installation & exécution](#️-installation--exécution)
- [Déploiement (Posit Cloud / Connect)](#️-déploiement-posit-cloud--posit-connect)
- [Limites](#-limites)

## 📖 Contexte

Une équipe d'analystes juniors accompagne un programme de santé publique qui collabore avec
un ministère de la santé. Ce dernier collecte des données de consultations dans plusieurs
centres de santé du pays — mais comme (très) souvent dans la réalité, **les données sont
sales**. L'objectif : transformer `dirty data → clean data → business insights`, exactement
le travail d'un data analyst, en suivant un workflow complet, de l'import au dashboard.

## 🗂️ Données

- **10 300 consultations** simulées, réparties dans **150 centres de santé** et **10 régions**
  du Cameroun
- 12 variables : identifiant patient, date, région, district, établissement, âge, genre,
  diagnostic, coût du traitement, disponibilité du médicament, type de consultation, statut
  d'assurance
- Dataset **simulé à des fins pédagogiques**, mais avec des défauts réalistes injectés
  volontairement (voir section qualité des données)

## 🔄 Workflow d'analyste

Le projet suit le pipeline standard d'un data analyst, un script par étape (`scripts/`) :

| # | Étape | Script |
|---|-------|--------|
| 1 | Import | [`01_import_exploration.R`](scripts/01_import_exploration.R) |
| 2 | Exploration | [`01_import_exploration.R`](scripts/01_import_exploration.R) |
| 3 | Data cleaning | [`02_data_cleaning.R`](scripts/02_data_cleaning.R) |
| 4 | Transformation | [`03_transformation.R`](scripts/03_transformation.R) |
| 5 | Analyse business | [`04_analyse_business.R`](scripts/04_analyse_business.R) |
| 6 | Visualisation | [`05_visualisation.R`](scripts/05_visualisation.R) |
| 7 | Statistiques descriptives | [`06_stats_descriptives.R`](scripts/06_stats_descriptives.R) |
| 8 | Dashboard | [`dashboard/`](dashboard) (Shiny) |
| 9 | Reporting | [`outputs/rapport/rapport_final.html`](outputs/rapport/rapport_final.html) |
| 10 | Recommandations | section finale du rapport |

## 🧹 Qualité des données : de "sale" à fiable

| Problème détecté | Ampleur | Traitement appliqué |
|---|---|---|
| Valeurs manquantes | 5 à 8 % selon la variable | Conservées comme catégorie explicite **"Non renseigné"** (transparence, pas de perte d'information) |
| Doublons exacts | 232 lignes identiques | Supprimées |
| Catégories incohérentes | 13 variantes (`LITTORAL`/`litoral`/`Littoral`, `SW`/`sud ouest`, `M`/`male`...) | Harmonisées vers les valeurs canoniques |
| Dates hétérogènes | 200 lignes au format `DD/MM/YYYY` | Uniformisées au format ISO `YYYY-MM-DD` |
| Âges aberrants | 50 valeurs (< 0 ou > 110 ans) | Marquées comme valeurs manquantes |
| Coûts aberrants | 50 valeurs (négatives ou extrêmes) | Marquées comme valeurs manquantes (seuil = Q3 + 3×IQR) |

➡️ **10 300 → 10 068 lignes** exploitables après nettoyage.

## 📊 Résultats clés

- 🩺 **Anémie, malnutrition et infections respiratoires** concentrent plus d'**1 consultation
  sur 3** — des pathologies largement évitables ou détectables précocement
- 💊 Taux moyen de **rupture de stock de médicaments : 18 %**, avec des pics à plus de **20 %**
  dans certaines régions (Est, Centre, Sud)
- 🛡️ Seulement **35,1 %** des patients sont couverts par une assurance santé ; la région
  **Nord** affiche le taux le plus faible (**33,4 %**)
- 💰 Reste à charge total supporté par les patients **non assurés** : environ
  **102 160 milliers de FCFA** sur la période observée
- 📈 Aucune corrélation entre âge et coût du traitement (r ≈ 0,02) — le coût dépend de la
  pathologie, pas de l'âge du patient

*(Détail complet, méthodologie et recommandations priorisées dans le [rapport final](outputs/rapport/rapport_final.html).)*

## 🖥️ Dashboard interactif

Dashboard Shiny à 6 onglets, charte graphique "santé" (palette validée pour le contraste et
le daltonisme), filtres globaux (région, période, pathologie, type de consultation, assurance)
appliqués en temps réel à tous les graphiques et tableaux.

### Vue d'ensemble
KPI clés (consultations, coût total, rupture de stock, couverture d'assurance, âge moyen),
tendance mensuelle, top régions et pathologies.

<img src="assets/screenshots/01_vue_ensemble.png" width="900" alt="Vue d'ensemble du dashboard">

### Analyse régionale
Comparaison des régions : volume, rupture de stock, couverture d'assurance, tableau récapitulatif.

<img src="assets/screenshots/02_analyse_regionale.png" width="900" alt="Analyse régionale">

### Pathologies
Fréquence, coût moyen, profil démographique (âge, genre) par pathologie.

<img src="assets/screenshots/03_pathologies.png" width="900" alt="Analyse des pathologies">

### Finances & Assurance
Reste à charge assurés vs. non-assurés, distribution des coûts de traitement.

<img src="assets/screenshots/04_finances_assurance.png" width="900" alt="Finances et assurance">

### Qualité des données
Traçabilité complète du nettoyage : valeurs manquantes brutes, catégories corrigées.

<img src="assets/screenshots/05_qualite_donnees.png" width="900" alt="Qualité des données">

### Explorateur
Table de données filtrable, triable et exportable en CSV.

<img src="assets/screenshots/06_explorateur.png" width="900" alt="Explorateur de données">

## 📑 Rapport final

Un rapport R Markdown auto-généré ([`outputs/rapport/rapport_final.html`](outputs/rapport/rapport_final.html))
reprend l'ensemble de l'analyse : résumé exécutif, méthodologie, qualité des données, résultats
détaillés, statistiques descriptives et **recommandations priorisées** pour le ministère de la
santé.

<img src="assets/screenshots/07_rapport_final.png" width="900" alt="Aperçu du rapport final">

## 🛠️ Stack technique

- **R 4.6** — [tidyverse](https://www.tidyverse.org/) (import, wrangling, ggplot2), lubridate, janitor, scales
- **Shiny** + **bslib** (thème Bootstrap 5 sur mesure) + **plotly** (graphiques interactifs) + **DT** (tableaux)
- **R Markdown** pour le rapport final
- **rsconnect** pour le déploiement

## 📁 Structure du projet

```
data/
  raw/    dataset_sante_cameroun.csv        Dataset brut (10 300 lignes)
  clean/  dataset_clean.rds / .csv          Après nettoyage
          dataset_transformed.rds / .csv    Après feature engineering

scripts/
  00_setup.R                   Packages, palette santé validée, thème ggplot
  01_import_exploration.R      Import + exploration
  02_data_cleaning.R           Nettoyage (NA, doublons, catégories, dates, outliers)
  03_transformation.R          Feature engineering (âge, coûts, reste à charge...)
  04_analyse_business.R        Réponses aux questions métier
  05_visualisation.R           Graphiques ggplot2
  06_stats_descriptives.R      Statistiques et tests

outputs/
  figures/                     Graphiques exportés en PNG
  business/                    Tables de résultats (.rds)
  rapport/                     Rapport R Markdown + HTML

dashboard/                     Application Shiny "Observatoire Santé Cameroun"
  global.R / ui.R / server.R
  www/styles.css                Charte graphique santé
  data/                          Copie autonome des données
  manifest.json                  Manifeste de déploiement (rsconnect)

assets/screenshots/            Captures d'écran utilisées dans ce README
```

## ▶️ Installation & exécution

**Prérequis** : R ≥ 4.3, RStudio (recommandé).

```r
install.packages(c(
  "tidyverse", "lubridate", "janitor", "scales", "stringdist",
  "shiny", "bslib", "bsicons", "plotly", "DT", "shinycssloaders",
  "rmarkdown", "knitr", "rsconnect"
))
```

Exécuter le pipeline complet depuis la racine du projet :

```r
source("scripts/01_import_exploration.R")
source("scripts/02_data_cleaning.R")
source("scripts/03_transformation.R")
source("scripts/04_analyse_business.R")
source("scripts/05_visualisation.R")
source("scripts/06_stats_descriptives.R")
```

Lancer le dashboard :

```r
shiny::runApp("dashboard")
```

Générer le rapport :

```r
rmarkdown::render("outputs/rapport/rapport_final.Rmd")
```

> Si les données sources changent, relancer `02_data_cleaning.R` et `03_transformation.R`,
> puis copier `data/clean/dataset_transformed.rds` vers `dashboard/data/` pour mettre à jour
> le dashboard.

## ☁️ Déploiement (Posit Cloud / Posit Connect)

Le fichier [`dashboard/manifest.json`](dashboard/manifest.json) a été généré avec
`rsconnect::writeManifest()` : il fige les 85 dépendances R de l'application pour un
déploiement reproductible.

**Depuis Posit Cloud / R local :**

```r
install.packages("rsconnect")
rsconnect::setAccountInfo(name = "<compte>", token = "<token>", secret = "<secret>")
rsconnect::deployApp(appDir = "dashboard", appName = "observatoire-sante-cameroun")
```

**Depuis Posit Connect (déploiement Git)** : pointer le contenu vers le sous-dossier
`dashboard/` du dépôt — Connect détecte automatiquement `manifest.json` et reconstruit
l'environnement à partir des versions de packages qui y sont figées.

Pour régénérer le manifeste après une modification du dashboard :

```r
rsconnect::writeManifest(appDir = "dashboard")
```

## ⚠️ Limites

- Données **simulées** à des fins pédagogiques : montants (FCFA) et échelles sont indicatifs
- L'hypothèse de remboursement d'assurance (70 %) est une approximation générique
- Historique limité à 517 dates distinctes — une analyse de saisonnalité plus fine
  nécessiterait un historique plus long

---

<p align="center"><sub>Projet réalisé en R — tidyverse · ggplot2 · Shiny · R Markdown</sub></p>

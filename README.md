## 7003 H3 – Family Typology (K-means + KNN)

This folder contains an R script to perform the H3 analysis for course 7003:  
family type differentiation using **K-means clustering** and **KNN validation**.

### 1. Files

- **`df2000.csv`**: Input data (one row per household).
- **`7003_H3_clustering_knn.R`**: Main analysis script.
- **`figures/`**: Output folder. All plots are automatically saved here as PNG files.

### 2. Requirements

- R (version 4.x recommended)
- R packages:
  - `tidyverse`
  - `tidymodels`
  - `cluster`

Install (once) in R:

```r
install.packages(c("tidyverse", "tidymodels", "cluster"))
```

### 3. How to run the analysis

1. Set the working directory to this folder, e.g. in R / RStudio:

```r
setwd("G:/programs/R/test1")  # adjust path if needed
```

2. Make sure `df2000.csv` is in the same folder as the script.
3. Open and run `7003_H3_clustering_knn.R` _from top to bottom_.
   - You can run it in VS Code, RStudio, or from terminal:

```r
source("7003_H3_clustering_knn.R")
```

4. After the script finishes:
   - All figures will be saved automatically under `figures/`.
   - Key numerical results (cluster summaries, KNN metrics, confusion matrices) will be printed in the console.

### 4. Main steps in the script (overview)

- **Module 0 – Setup & data loading**
  - Load packages, set random seed, read `df2000.csv`, create `figures/` folder.

- **Module 1 – Construct core indicators for H3**
  - Create three key variables:
    - `log_family_income = log(family_income + 1)`
    - `log_edu_invest = log(edu_invest + 1)`
    - `medical_burden = medical_exp / (family_income + 1)`

- **Module 2 – K-means clustering**
  - Compare different numbers of clusters \(K = 2, \dots, 8\) using:
    - Elbow plot (total within-cluster sum of squares).
    - Average silhouette width.
  - Choose a final `k_value` (default in the script: **4**) and run K-means again.
  - Print cluster sizes and mean values on the three core indicators.

- **Module 3 – PCA visualization**
  - Run PCA on the standardized indicators and plot clusters in the PC1–PC2 space.

- **Module 4 – Basic visualizations**
  - Scatter plots:
    - `log_family_income` vs `log_edu_invest`.
    - `log_family_income` vs `medical_burden`.
  - Bar chart of cluster means on the three core indicators.

- **Module 5 – KNN validation**
  - Use background variables (income, education, family structure, urban, region, etc.) to predict the cluster labels.
  - Evaluate performance with accuracy, Cohen’s kappa and a confusion matrix heatmap.

### 5. Where to find the main figures

After running the script, the main plots are:

- `fig_elbow_k.png` – Elbow plot for different K.
- `fig_silhouette_k.png` – Average silhouette width for different K.
- `fig_pca_clusters.png` – Clusters in PCA (PC1–PC2) space.
- `fig_scatter_income_edu.png` – Income vs education investment by cluster.
- `fig_scatter_income_medical.png` – Income vs medical burden by cluster.
- `fig_cluster_means.png` – Cluster means on the three core indicators.
- `fig_knn_confmat_heatmap.png` – KNN confusion matrix (heatmap).



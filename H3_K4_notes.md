## H3: Interpretation Notes for K = 4 Solution

This note summarizes how to **explain the K = 4 clustering solution** and the main figures produced by `7003_H3_clustering_knn.R`.  
You can adapt the English sentences directly into your report or slides.

---

### 1. Choice of K = 4 (why 4 clusters)

- **Short English explanation**
  - “We first explored solutions with \(K = 2, \dots, 8\) using the elbow plot and the average silhouette width.  
    Although \(K = 2\) yields the highest silhouette value, it essentially separates only a tiny group of 7 extreme households from all the others, which is not very informative as a typology.  
    Compared with \(K = 2\) and \(K = 3\), the solution with \(K = 4\) provides three substantive and reasonably sized clusters, which show clear differences on the three core indicators.  
    Therefore, we focus on the K = 4 solution in the following analysis.”

- **Key idea in Chinese（便于自己理解，用不用写都可以）**
  - K = 2 虽然“分得最干净”，但其实只是把 7 户极端家庭单拎出来，剩下 2000 多户全在一个类里，  
    很难当成有解释力的“家庭类型”来讲。
  - K = 4 时，我们得到 **3 个规模适中、特征清晰的主要类型 + 1 个极少数的极端组**，  
    更适合作为 H3 的主体分析方案。

---

### 2. Description of the four clusters (K = 4)

Assume the cluster summary for K = 4 looks like this (numbers from the console output):

- Cluster 1: \(n = 1262\), high `mean_log_family_income`, high `mean_log_edu_invest`, very low `mean_medical_burden`.
- Cluster 2: \(n = 971\), lower income, lower education investment, higher medical burden.
- Cluster 4: \(n = 250\), medium–high income, **very low** education investment, medium medical burden.
- Cluster 3: \(n = 7\), almost zero income and extremely high medical burden (extreme outliers).

You can describe them as follows:

- **Cluster 1 – “High-income, high-education, low-burden households”**
  - “Cluster 1 (about half of all households) is characterized by relatively high logged family income, high educational investment, and very low medical burden.  
     This group can be interpreted as economically advantaged families who are able to invest heavily in children’s education while facing little financial pressure from medical expenses.”

- **Cluster 2 – “Lower-income, higher-burden households”**
  - “Cluster 2 (about 40% of households) shows lower family income and education investment, combined with a substantially higher medical burden.  
     These households appear to be more financially constrained and more exposed to health-related economic risks.”

- **Cluster 4 – “High-income but low-education-investment households”**
  - “Cluster 4 (around 10% of households) has medium to high income but invests very little in education while facing a moderate level of medical burden.  
     One possible interpretation is that these families have the economic capacity but choose not to prioritize educational spending, or they allocate resources to other domains.”

- **Cluster 3 – “Extreme cases (outliers)”**
  - “Cluster 3 consists of only 7 households with almost zero income and extremely high medical burden.  
     Given the very small size and extreme values, we treat this group as special cases or outliers rather than a main family type, and focus our substantive interpretation on the other three clusters.”

---

### 3. How to read each main figure (for K = 4)

#### 3.1 `fig_elbow_k.png` – Elbow plot

- **What it shows**
  - X-axis: number of clusters \(K\).  
  - Y-axis: total within-cluster sum of squares (how compact the clusters are).
  - As K increases, the total within-cluster sum decreases, but with diminishing returns.
- **How to explain in the report**
  - “The elbow plot shows that the total within-cluster sum of squares decreases rapidly when K increases from 2 to 4, and the gains become smaller afterwards.  
     This suggests that solutions with around 3–4 clusters provide a reasonable trade-off between model complexity and within-cluster homogeneity.”

#### 3.2 `fig_silhouette_k.png` – Average silhouette width

- **What it shows**
  - X-axis: K, Y-axis: average silhouette width.
  - Higher silhouette values indicate better separation between clusters.
- **How to explain**
  - “The average silhouette width is highest at K = 2, but this solution mainly separates a tiny group of extreme households from all others.  
     For K = 3 and K = 4, the silhouette values are lower but still acceptable, and the resulting clusters are more interpretable from a substantive point of view.”

#### 3.3 `fig_pca_clusters.png` – PCA plot of clusters

- **What it shows**
  - Each point is a household, positioned by the first two principal components (PC1 and PC2) of the three core indicators.
  - Colors indicate clusters; ellipses roughly show the spread of each cluster.
- **How to explain**
  - “The PCA plot visualizes the four clusters in a two-dimensional space.  
     The three main clusters (1, 2 and 4) occupy distinct regions, indicating that they differ systematically in the combination of income, education investment and medical burden.  
     The small outlier group (cluster 3) is located far away from the bulk of the data.”

#### 3.4 `fig_scatter_income_edu.png` – Income vs education investment

- **What it shows**
  - X-axis: `log(family_income + 1)`.  
  - Y-axis: `log(edu_invest + 1)`.  
  - Color: cluster.
- **How to explain**
  - “This scatter plot shows how clusters differ in the joint distribution of income and education investment.  
     Cluster 1 occupies the high-income and high-education region, cluster 2 is concentrated in the lower-income and lower-education area, and cluster 4 has higher income but much lower education spending compared with cluster 1.”

#### 3.5 `fig_scatter_income_medical.png` – Income vs medical burden

- **What it shows**
  - X-axis: `log(family_income + 1)`.  
  - Y-axis: medical burden.  
  - Color: cluster.
- **How to explain**
  - “This plot illustrates how medical burden varies with income across clusters.  
     Cluster 1 combines higher income with very low medical burden, while cluster 2 shows lower income and substantially higher medical burden.  
     Cluster 4 lies in between, with medium–high income and a moderate level of medical burden.”

#### 3.6 `fig_cluster_means.png` – Cluster means on three indicators

- **What it shows**
  - Bar chart of mean values of the three core indicators by cluster.
- **How to explain**
  - “The bar chart summarizes the differences between clusters on the three key indicators.  
     It clearly shows that cluster 1 is high-income/high-education/low-burden, cluster 2 is lower-income/lower-education/high-burden,  
     and cluster 4 combines medium–high income with very low education investment and moderate medical burden.”

#### 3.7 `fig_knn_confmat_heatmap.png` – KNN confusion matrix

- **What it shows**
  - Heatmap of predicted vs true clusters from the KNN model.
- **How to explain**
  - “The KNN confusion matrix shows that the three main clusters can be distinguished to a reasonable extent based on background variables such as income, education, family structure and region.  
     The overall accuracy is moderate (about 0.62), but Cohen’s kappa is relatively higher (around 0.33), indicating that the model performs better than chance after accounting for class imbalance.  
     This suggests that the identified clusters are not purely statistical artifacts, but reflect meaningful differences in family background.”

---

### 4. One-paragraph summary you can copy into the report

> “Using K-means clustering on three core indicators (logged family income, logged educational investment and medical burden), we explored solutions with different numbers of clusters.  
> Although K = 2 yields the highest silhouette value, this solution mainly isolates a tiny group of extreme households.  
> We therefore focus on the K = 4 solution, which provides three substantive and reasonably sized family types:  
> (1) high-income, high-education, low-burden households;  
> (2) lower-income, higher-burden households with limited educational investment; and  
> (3) high-income but low-education-investment households with moderate medical burden.  
> A very small group of extreme cases (n = 7) is treated as outliers rather than a main type.  
> The KNN validation based on background variables yields a moderate accuracy and a relatively high Cohen’s kappa, suggesting that these clusters capture systematic and interpretable differences in family conditions.”



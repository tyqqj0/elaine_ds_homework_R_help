############################################################
# 7003 - H3 家庭类型分化分析：K-Means 聚类 + KNN 验证
# 说明：
#   - 可以按模块依次运行，每一段都相对独立、便于调试
#   - 默认使用实际变量进行聚类（非预测值），后续如需改为使用预测值，
#     只需在聚类特征部分替换/增加相应变量即可
############################################################

## ---------------------------------------------------------
## 模块 0：环境准备与数据加载
## ---------------------------------------------------------

library(tidyverse)
library(tidymodels)
library(cluster)   # 计算 silhouette（轮廓系数）用

# 为保证结果可复现，设置随机种子
set.seed(123)

# 如无则自动创建保存图片的文件夹
if (!dir.exists("figures")) {
  dir.create("figures")
}

# 读取数据（注意：这里使用相对路径，需保证当前工作目录下有 df2000.csv）
df <- read_csv("df2000.csv")

# 简要查看数据结构（可选）
glimpse(df)


## ---------------------------------------------------------
## 模块 1：构造用于 H3 的核心指标
##   - 收入维度：log_family_income = log(family_income + 1)
##   - 教育投入维度：log_edu_invest = log(edu_invest + 1)
##   - 医疗负担维度：medical_burden = medical_exp / (family_income + 1)
## ---------------------------------------------------------

df_h3 <- df %>%
  mutate(
    log_family_income = log(family_income + 1),
    log_edu_invest    = log(edu_invest + 1),
    medical_burden    = medical_exp / (family_income + 1)
  )

# 只保留聚类所需的字段，并去掉缺失值
cluster_data <- df_h3 %>%
  select(
    fid22,
    log_family_income,
    log_edu_invest,
    medical_burden
  ) %>%
  drop_na()

# 查看用于聚类的数据前几行（可选）
head(cluster_data)


## ---------------------------------------------------------
## 模块 2：K-Means 聚类
##   Part A：先用多种 K 画 Elbow 图 & 轮廓系数图，帮助选择簇数
##   Part B：选定一个 K（默认 4）后再做一次正式聚类 + 后续分析
## ---------------------------------------------------------

# 取出用于聚类的数值特征矩阵
cluster_features <- cluster_data %>%
  select(
    log_family_income,
    log_edu_invest,
    medical_burden
  )

# 对特征进行标准化，避免量纲差异
cluster_features_scaled <- cluster_features %>%
  scale() %>%
  as_tibble()

# ---------- Part A：多 K 比较（Elbow + 轮廓系数 + 簇大小） ----------

# 可以根据需要调整 K 的范围，比如 2:6、2:8 等
k_range <- 2:8

# 为了计算 silhouette，先把距离矩阵算好（只算一次，后面复用）
dist_mat <- dist(cluster_features_scaled)

set.seed(123)
k_results <- map_dfr(
  k_range,
  function(k) {
    km <- kmeans(
      x       = cluster_features_scaled,
      centers = k,
      nstart  = 25
    )

    # 轮廓系数（平均轮廓宽度，越大越好，典型范围 0~1）
    sil <- silhouette(km$cluster, dist_mat)
    tibble(
      k              = k,
      tot_withinss   = km$tot.withinss,          # Elbow 图用：簇内平方和，越小越好
      avg_sil_width  = mean(sil[, 3])           # 平均轮廓系数
    )
  }
)

print(k_results)

# Elbow 图：看 tot_withinss 随 k 增长的“拐点”
ggplot(k_results,
       aes(x = k, y = tot_withinss)) +
  geom_line() +
  geom_point() +
  scale_x_continuous(breaks = k_range) +
  labs(
    title = "Elbow plot for different numbers of clusters (K)",
    x     = "Number of clusters (K)",
    y     = "Total within-cluster sum of squares"
  ) +
  theme_minimal()
ggsave("figures/fig_elbow_k.png", width = 7, height = 5, dpi = 300)

# 轮廓系数图：平均轮廓宽度，通常“峰值”附近是较好的 K
ggplot(k_results,
       aes(x = k, y = avg_sil_width)) +
  geom_line() +
  geom_point() +
  scale_x_continuous(breaks = k_range) +
  labs(
    title = "Average silhouette width for different K",
    x     = "Number of clusters (K)",
    y     = "Average silhouette width"
  ) +
  theme_minimal()
ggsave("figures/fig_silhouette_k.png", width = 7, height = 5, dpi = 300)

# ---------- Part B：选定一个 K 后，做正式聚类 ----------

# 建议做法：
# 1. 先运行到这里，观察上面两个图（Elbow + 轮廓系数）；
# 2. 根据图形和研究解释需要，选一个你觉得最合理的 K；
# 3. 在下面修改 k_value，再从这里往下重新运行一次。

# 设定最终使用的聚类簇数（可以根据上面的图来调整）
k_value <- 4

set.seed(123)
kmeans_fit <- kmeans(
  x       = cluster_features_scaled,
  centers = k_value,
  nstart  = 25
)

# 将聚类结果（簇标签）加入到 cluster_data 中
cluster_data <- cluster_data %>%
  mutate(
    cluster = factor(kmeans_fit$cluster)
  )

# 将聚类标签回并到原始数据框中（方便后续 KNN 和描述统计）
df_with_cluster <- df_h3 %>%
  left_join(
    cluster_data %>% select(fid22, cluster),
    by = "fid22"
  )

# 聚类中心（在原始尺度上的均值概览）
cluster_summary <- cluster_data %>%
  group_by(cluster) %>%
  summarise(
    n                    = n(),
    mean_log_family_income = mean(log_family_income),
    mean_log_edu_invest    = mean(log_edu_invest),
    mean_medical_burden    = mean(medical_burden),
    .groups = "drop"
  )

print(cluster_summary)


## ---------------------------------------------------------
## 模块 3：降维（PCA）后的整体聚类可视化
##   - 用主成分分析（PCA）把 3 个核心指标压缩到 2 维
##   - 在 PC1-PC2 平面上画出聚类结果，适合作为汇报中的总览图
## ---------------------------------------------------------

# 使用标准化后的特征做 PCA（与 kmeans 输入一致）
pca_fit <- prcomp(cluster_features_scaled, center = FALSE, scale. = FALSE)

pca_scores <- as_tibble(pca_fit$x[, 1:2]) %>%  # 只取前两主成分
  mutate(
    fid22   = cluster_data$fid22,
    cluster = cluster_data$cluster
  )

ggplot(pca_scores,
       aes(x = PC1,
           y = PC2,
           color = cluster)) +
  geom_point(alpha = 0.7, size = 1.5) +
  # 可选：画出每一类的大致“椭圆范围”，方便视觉上看出类型边界
  stat_ellipse(level = 0.8, linewidth = 0.6, alpha = 0.5) +
  labs(
    title = "Clusters of family types in PCA space",
    subtitle = "Based on log(income), log(education investment) and medical burden",
    x     = "Principal component 1 (PC1)",
    y     = "Principal component 2 (PC2)",
    color = "Cluster"
  ) +
  theme_minimal()
ggsave("figures/fig_pca_clusters.png", width = 8, height = 6, dpi = 300)


## ---------------------------------------------------------
## 模块 4：聚类结果的基础可视化
##   - 3.1 收入 vs 教育投入（看不同类型在“教育优先度”上的差异）
##   - 3.2 收入 vs 医疗负担（看不同类型在“医疗压力”上的差异）
##   - 3.3 各类型在三维指标上的均值对比柱状图
## ---------------------------------------------------------

# 3.1 收入 vs 教育投入
ggplot(cluster_data,
       aes(x = log_family_income,
           y = log_edu_invest,
           color = cluster)) +
  geom_point(alpha = 0.6) +
  labs(
    title = "Clusters in the income–education investment space",
    x     = "log(family_income + 1)",
    y     = "log(edu_invest + 1)",
    color = "Cluster"
  ) +
  theme_minimal()
ggsave("figures/fig_scatter_income_edu.png", width = 7, height = 5, dpi = 300)

# 3.2 收入 vs 医疗负担
ggplot(cluster_data,
       aes(x = log_family_income,
           y = medical_burden,
           color = cluster)) +
  geom_point(alpha = 0.6) +
  labs(
    title = "Clusters in the income–medical burden space",
    x     = "log(family_income + 1)",
    y     = "Medical burden (medical_exp / (family_income + 1))",
    color = "Cluster"
  ) +
  theme_minimal()
ggsave("figures/fig_scatter_income_medical.png", width = 7, height = 5, dpi = 300)

# 3.3 三维核心指标的均值对比
cluster_means_long <- cluster_summary %>%
  select(
    cluster,
    mean_log_family_income,
    mean_log_edu_invest,
    mean_medical_burden
  ) %>%
  pivot_longer(
    cols      = -cluster,
    names_to  = "variable",
    values_to = "mean_value"
  )

ggplot(cluster_means_long,
       aes(x = variable,
           y = mean_value,
           fill = cluster)) +
  geom_col(position = "dodge") +
  labs(
    title = "Cluster means on three key indicators",
    x     = NULL,
    y     = "Mean (original scale)",
    fill  = "Cluster"
  ) +
  theme_minimal()
ggsave("figures/fig_cluster_means.png", width = 8, height = 5, dpi = 300)


## ---------------------------------------------------------
## 模块 4：KNN 验证——用家庭背景变量预测“聚类类型”
##   - 思路：如果基于家庭背景（收入、教育、结构、地区等）就能
##           较高精度预测 cluster，说明这些类型具有“可识别的结构特征”，
##           是稳定的类型分化，而非纯噪声。
## ---------------------------------------------------------

# 4.1 准备 KNN 数据集
#     - 目标变量：cluster（聚类类型）
#     - 特征：与之前机器学习中类似的一组家庭背景变量

knn_data <- df_with_cluster %>%
  filter(!is.na(cluster)) %>%
  mutate(
    cluster = factor(cluster),
    urban   = factor(urban),
    region  = factor(region)
  ) %>%
  select(
    cluster,
    family_income,
    edu_invest,
    medical_exp,
    edu_p,
    family_size,
    child_count,
    elderly_count,
    urban,
    region
  ) %>%
  drop_na()

# 4.2 划分训练集 / 测试集
set.seed(123)
knn_split <- initial_split(knn_data, prop = 0.8, strata = cluster)
knn_train <- training(knn_split)
knn_test  <- testing(knn_split)

# 4.3 构建 recipe：对数值变量标准化，对分类变量做虚拟编码
knn_recipe <- recipe(cluster ~ ., data = knn_train) %>%
  step_normalize(all_numeric_predictors()) %>%
  step_dummy(all_nominal_predictors())

# 4.4 定义 KNN 模型（这里先固定 K = 5 邻居）
knn_spec <- nearest_neighbor(
  mode        = "classification",
  neighbors   = 5,
  weight_func = "rectangular"
) %>%
  set_engine("kknn")

# 4.5 组装 workflow 并拟合
knn_workflow <- workflow() %>%
  add_recipe(knn_recipe) %>%
  add_model(knn_spec)

set.seed(123)
knn_fit <- fit(knn_workflow, data = knn_train)

# 4.6 在测试集上预测 & 评估
knn_pred <- predict(knn_fit, knn_test) %>%
  bind_cols(knn_test %>% select(cluster))

metrics_knn <- knn_pred %>%
  metrics(truth = cluster, estimate = .pred_class)

print(metrics_knn)

conf_mat_knn <- knn_pred %>%
  conf_mat(truth = cluster, estimate = .pred_class)

print(conf_mat_knn)

# 可视化混淆矩阵（热力图）
conf_mat_plot <- autoplot(conf_mat_knn, type = "heatmap") +
  labs(
    title = "KNN classification of clusters - confusion matrix",
    x     = "Truth",
    y     = "Prediction"
  )
conf_mat_plot
ggsave("figures/fig_knn_confmat_heatmap.png", plot = conf_mat_plot,
       width = 7, height = 5, dpi = 300)


############################################################
# 提示：
# - 如需调整聚类数 K，请修改上面的 k_value，并重新运行：
#   模块 2（kmeans） + 模块 3（可视化） + 模块 4（KNN）
# - 如需改用模型预测值（如 edu_invest_pred、medical_burden_pred）进行聚类，
#   可在模块 1 中新增这些变量，并在模块 2 的 cluster_features 中替换/加入。
############################################################



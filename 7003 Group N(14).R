# --- 第一部分：准备工作 ---

# 1. 安装并加载 "tidyverse" 工具包 (如果还没安装过)
# install.packages("tidyverse")
library(tidyverse)

# 2. 读取你的CSV文件
my_data <- read_csv("F:/HuaweiMoveData/Users/西果时光/Desktop/HKU SDA/7003 Machine learning/Group/df2000.csv")

# 3. 快速检视数据，确保核心变量已正确加载
head(my_data)
# 查看核心变量的数据类型和基本信息
# 确保 family_income, edu_p, edu_invest 都在里面，并且是数值型(numeric/integer)
str(my_data)

# 查看核心变量的描述性统计，对数据分布有个初步印象
summary(my_data[, c("family_income", "edu_p", "edu_invest")])


# --- 第二部分：数据预处理 ---

# 使用 mutate() 函数创建两个新的 log 转换后的变量
# 我们使用 log(x + 1) 来处理变量中可能存在的 0 值
my_data <- my_data %>%
  mutate(
    log_family_income = log(family_income + 1),
    log_edu_invest    = log(edu_invest + 1)
  )

# 检查一下新变量是否创建成功
# 你应该能在数据框的最后看到 log_family_income 和 log_edu_invest 两列
head(my_data)


# --- 第三部分：核心分析 ---

# 第1步：检验总效应
model1 <- lm(log_edu_invest ~ log_family_income, data = my_data)
summary(model1)
# 第2步：检验路径 a (X -> M)
model2 <- lm(edu_p ~ log_family_income, data = my_data)
summary(model2)
# 第3步：检验路径 b 和 c'
model3 <- lm(log_edu_invest ~ log_family_income + edu_p, data = my_data)
summary(model3)


#-----训练一个机器学习模型来预测 edu_invest------
# ----------------------------------------------------
# 第零步：环境准备
# ----------------------------------------------------
library(tidyverse)
library(tidymodels)
library(ranger)
library(DALEX)
library(DALEXtra)

# ----------------------------------------------------
# 第一步：加载和准备数据 (已根据你的变量名修改)
# ----------------------------------------------------

full_data <- read.csv("F:/HuaweiMoveData/Users/西果时光/Desktop/HKU SDA/7003 Machine learning/Group/df2000.csv")

target_column <- "edu_invest"

# 定义所有用作预测的特征列
# 我们排除了目标变量 'edu_invest' 和ID 'fid22'
feature_columns <- c(
  "medical_exp", 
  "family_income", 
  "urban", 
  "region", 
  "edu_p",  # 假设这是父母教育水平
  "family_size", 
  "child_count", 
  "elderly_count"
)

# 【最佳实践】如果 urban 和 region 是分类变量（比如0/1或者1/2/3），最好将它们转为因子(factor)
# 这样模型能更好地理解它们是类别而不是连续的数值
full_data <- full_data %>%
  mutate(
    across(c(urban, region), as.factor)
  )

# 为了结果可复现，设置一个随机种子
set.seed(123)

# 1. 将数据分割为训练集和测试集
data_split <- initial_split(full_data, prop = 0.8, strata = edu_invest)
train_data <- training(data_split)
test_data  <- testing(data_split)

# 2. 分离出用于 DALEX 的特征集(X)和目标(y)
# 这一步现在可以正常运行了！
X_train <- train_data %>% select(all_of(feature_columns))
y_train <- train_data[[target_column]]

print("数据准备和分割完成！")

# ----------------------------------------------------
# 第二步：训练一个随机森林模型 (代码无需修改)
# ----------------------------------------------------
# 这部分代码是通用的，它会自动使用上面定义好的变量名

# 1. 定义模型规格
rf_spec <- rand_forest(trees = 1000) %>%
  set_engine("ranger", importance = "permutation") %>%
  set_mode("regression")

# 2. 创建一个工作流 (workflow)
rf_workflow <- workflow() %>%
  add_model(rf_spec) %>%
  # 自动根据你的变量名创建公式，例如：edu_invest ~ medical_exp + family_income + ...
  add_formula(as.formula(paste(target_column, "~", paste(feature_columns, collapse = " + "))))

# 3. 训练模型
print("正在训练随机森林模型...")
trained_rf_model <- fit(rf_workflow, data = train_data)
print("模型训练完成！")

# ----------------------------------------------------
# 第三步：创建 Explainer 并进行 DALEX 分析 (已修正)
# ----------------------------------------------------

# 1. 创建 DALEX Explainer (这部分是正确的，无需修改)
print("正在创建 DALEX Explainer...")
explainer_rf <- DALEX::explain(
  model = trained_rf_model,
  data = X_train,
  y = y_train,
  label = "Random Forest"
)
print("Explainer 创建成功！")


# 2. 【关键修正】计算并绘制全局特征重要性 (使用 predict_parts)
print("正在计算 Shapley 值...(可能需要几分钟)")

# --- 从这里开始修改 ---
# 我们从训练集中随机抽取500个样本来计算SHAP值，以节省时间
# 如果你的数据集不大，也可以直接用整个 X_train
set.seed(456) # 保证抽样可复现
sample_data <- X_train[sample(nrow(X_train), 500), ]

# 使用 predict_parts() 并设置 type = "shap"
shap_values_rf <- predict_parts(
  explainer = explainer_rf, 
  new_observation = sample_data, 
  B = 25, # B 仍然是用于近似计算的排列次数
  type = "shap"
)
# --- 修改结束 ---

print("特征全局重要性图:")
# plot() 函数会自动将局部的 SHAP 值聚合成全局重要性图
plot(shap_values_rf)


# 3. 计算并绘制交互效应图 (这部分无需修改，可以继续运行)
print("正在计算交互效应图...")
pdp_interaction_rf <- model_profile(
  explainer_rf, 
  variables = "family_income",
  groups = "edu_p"
)

print("依赖图与交互效应:")
plot(pdp_interaction_rf)





































































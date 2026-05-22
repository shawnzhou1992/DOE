# DOE Research Methods

这是一个面向研发人员的 DOE（Design of Experiments，实验设计）研究方法知识库和 R 语言统计分析工具库。项目重点不是介绍 DOE 名词，而是建立一套可复用的研发工作流：

## Skill 包运行提示

本目录是 Codex Skill 封装版。下文保留原 `DOE_Research_Methods` 项目的稳定说明；在 Skill 包内实际运行 R 脚本时，请优先使用 `SKILL.md` 和 `tests/test_skill_workflow.md` 中的相对路径。

常用路径对应关系：

- 原项目 `DOE_Research_Methods/06_R_scripts/` 对应本 Skill 的 `scripts/R_scripts/`；
- 原项目 `DOE_Research_Methods/07_data_templates/` 对应本 Skill 的 `scripts/07_data_templates/`；
- 原项目 `DOE_Research_Methods/05_case_studies/case_data/` 的可运行示例已整理到本 Skill 的 `examples/`；
- 原项目 `DOE_Research_Methods/08_outputs/` 不随 Skill 分发，运行脚本后会在 `scripts/08_outputs/` 下重新生成；
- 原项目 `DOE_Research_Methods/09_R_library/` 不随 Skill 分发，运行依赖安装脚本后会在 `scripts/09_R_library/` 下本地生成。

Skill 包内快速示例：

```powershell
Rscript scripts/R_scripts/00_install_packages.R
Rscript scripts/R_scripts/02_screening_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/screening_example --prefix screening_example
Rscript scripts/R_scripts/07_generate_report.R --type screening --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/reports/screening_example --format html
```

```text
研究问题 -> DOE 方法选择 -> 设计矩阵 -> 实验数据 -> 统计模型 -> 研发结论 -> 下一轮实验
```

## 适用场景

本项目适用于研发团队在工艺开发、配方研究、方法学开发、材料筛选、性能优化和稳健性确认中系统使用 DOE。它既可作为 DOE 项目启动前的方法选择指南，也可作为实验数据分析后的统计判断清单。

## 统计分析重点

项目强调 DOE 数据进入统计模型后的分析逻辑，包括设计矩阵核对、因子编码、ANOVA、线性与二次回归、主效应、交互作用、别名结构、中心点、失拟检验、残差诊断、预测区间和确认实验。

## 结果解释逻辑

所有 DOE 结果都应从研发问题回到研发决策：先判断设计和数据是否可信，再判断模型是否充分，然后解释关键效应和风险边界，最后给出推荐条件、淘汰因素、补充实验或下一轮 DOE 方案。

## 如何从研究问题选择 DOE 方法

DOE 方法选择应从研发问题出发，而不是从软件菜单出发。建议按下面的问题树判断。

### 1. 你现在处于研发哪个阶段？

| 研发问题 | 推荐 DOE 方法 | 进入模块 |
|---|---|---|
| 因子很多，不知道哪些重要 | Plackett-Burman、部分因子设计 | `01_screening_design/` |
| 因子较少，想看清主效应和交互作用 | 全因子设计 | `01_screening_design/全因子设计.md` |
| 已筛出关键连续因子，想找最优条件 | RSM、CCD、Box-Behnken | `02_optimization_design/` |
| 已有推荐条件，想验证抗波动能力 | 稳健性设计、Taguchi 方法 | `03_robustness_design/` |
| 已完成实验，需要判断统计结论是否可靠 | ANOVA、回归、残差诊断、失拟检验 | `04_statistics_core/` |

### 2. 你的实验目标是什么？

- **筛选**：目标是缩小因素范围，重点看效应大小、方向、别名结构和下一轮确认。
- **建模**：目标是建立响应与因子的定量关系，重点看模型项、ANOVA、残差诊断和预测能力。
- **优化**：目标是寻找推荐条件或工艺窗口，重点看二次模型、响应面、预测区间和确认实验。
- **稳健性**：目标是降低噪声敏感性，重点看均值、波动、信噪比和控制因子-噪声因子交互。
- **确认**：目标是验证推荐条件是否稳定可重复，重点看确认实验、置信区间和风险边界。

### 3. 你的数据能支持什么统计结论？

在选择或解释 DOE 前，先确认：

- 是否有足够自由度估计误差；
- 是否有重复点或中心点；
- 是否存在区组、批次、日期或设备效应；
- 是否能独立估计交互作用；
- 是否存在别名结构或混杂；
- 模型是否只在设计空间内使用。

如果这些问题没有回答清楚，DOE 结论应保持探索性，而不是作为最终工艺结论。

## 项目结构

```text
DOE_Research_Methods/
├─ 00_overview/
├─ 01_screening_design/
├─ 02_optimization_design/
├─ 03_robustness_design/
├─ 04_statistics_core/
├─ 05_case_studies/
├─ 06_R_scripts/
│  ├─ 00_install_packages.R
│  ├─ 01_generate_design_matrix.R
│  ├─ 02_screening_analysis.R
│  ├─ 03_factorial_analysis.R
│  ├─ 04_rsm_analysis.R
│  ├─ 05_robustness_analysis.R
│  ├─ 06_plot_doe_figures.R
│  ├─ 07_generate_report.R
│  ├─ functions/
│  │  ├─ cli_utils.R
│  │  ├─ io_utils.R
│  │  ├─ model_utils.R
│  │  ├─ plot_utils.R
│  │  └─ report_text_utils.R
│  └─ templates/
│     ├─ screening_report.Rmd
│     ├─ rsm_report.Rmd
│     └─ robustness_report.Rmd
├─ 07_data_templates/
├─ 08_outputs/
├─ 09_R_library/
└─ README.md
```

## 模块说明

### `00_overview/`

建立 DOE 研发框架、方法总表和统计分析主线。建议作为所有 DOE 项目的入口阅读。

### `01_screening_design/`

覆盖全因子设计、部分因子设计、Plackett-Burman 设计和筛选设计统计分析。适用于研发早期多因素筛选。

### `02_optimization_design/`

覆盖响应面法、中心复合设计、Box-Behnken 设计和响应面统计分析。适用于少数关键连续因素的模型建立和优化。

### `03_robustness_design/`

覆盖稳健性设计、Taguchi 方法和稳健性统计分析。适用于工艺放大、方法耐用性和噪声因素挑战。

### `04_statistics_core/`

DOE 统计核心模块，包括 ANOVA、回归、主效应、交互作用、别名结构、中心点、失拟检验、残差诊断和统计判断清单。
其中 `确认实验设计与判断.md` 用于把 DOE 模型结论转化为确认实验方案和接受标准。

### `05_case_studies/`

完整模拟案例入口，用于展示从设计矩阵、实验数据、统计分析到研发结论的完整流程。`case_data/` 中保存每个案例的设计矩阵、模拟数据、ANOVA 表、回归系数表和汇总结果。

### `06_R_scripts/`

R 语言模板脚本：

- `00_install_packages.R`：安装和加载常用 DOE 分析包。
- `01_generate_design_matrix.R`：生成常用设计矩阵。
- `02_screening_analysis.R`：筛选设计分析模板。
- `03_factorial_analysis.R`：全因子或部分因子分析模板。
- `04_rsm_analysis.R`：响应面分析模板。
- `05_robustness_analysis.R`：稳健性分析模板。
- `06_plot_doe_figures.R`：常用 DOE 图形函数。
- `07_generate_report.R`：自动调用分析脚本并生成 DOE 报告。
- `functions/`：脚本共用函数，包括命令行参数、路径、输入输出、模型整理、绘图和报告文本工具。
- `templates/`：自动报告的 R Markdown 模板，包括筛选设计、响应面优化和稳健性研究三类报告。

### `07_data_templates/`

提供可直接改写的数据模板：

- `screening_data_template.csv`
- `rsm_data_template.csv`
- `robustness_data_template.csv`

### `08_outputs/`

R 脚本运行后的默认输出目录。该目录保存运行产物和示例输出说明，可删除并由脚本重新生成；封装为 Codex Skill 时不建议随源码分发 `08_outputs/`，避免把本机测试结果、HTML 报告和图片产物纳入 Skill 包。

- `design_matrices/`：设计矩阵；
- `tables/`：ANOVA、回归系数、最优条件和稳健性汇总；
- `figures/`：主效应图、交互作用图、Pareto 图、响应面图和残差诊断图；
- `reports/`：中文解释提示、环境信息和自动报告输出。

若需要展示示例结果，建议在文档中说明输出结构和可复现命令，而不是直接分发完整 `08_outputs/` 目录。

### `09_R_library/`

项目内本地 R 包库。脚本会优先使用该目录安装和加载依赖，避免 Windows 系统 R 目录无写入权限。该目录可删除，重新运行 `00_install_packages.R` 会自动重建。若使用 Git 管理项目，建议忽略该目录。

## 推荐使用流程

1. 从 `00_overview/DOE_研究框架.md` 定义研发问题。
2. 用 `00_overview/DOE_方法总表.md` 选择设计类型。
3. 阅读对应设计模块，明确设计矩阵、统计模型和结果解释边界。
4. 将实验数据整理成 `07_data_templates/` 的格式。
5. 使用 `06_R_scripts/` 中相应脚本完成分析。
6. 用 `04_statistics_core/DOE统计判断清单.md` 检查结论可靠性。
7. 在 `05_case_studies/` 的结构下沉淀案例和复盘。

## 快速运行

在项目上一级目录运行：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/00_install_packages.R
Rscript DOE_Research_Methods/06_R_scripts/01_generate_design_matrix.R
Rscript DOE_Research_Methods/06_R_scripts/02_screening_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/03_factorial_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/04_rsm_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/05_robustness_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/06_plot_doe_figures.R
Rscript DOE_Research_Methods/06_R_scripts/07_generate_report.R --type screening
```

## 命令行参数使用说明

以下核心分析脚本支持命令行参数：

- `02_screening_analysis.R`
- `03_factorial_analysis.R`
- `04_rsm_analysis.R`
- `05_robustness_analysis.R`

支持参数：

| 参数 | 含义 | 默认值 |
|---|---|---|
| `--data` | 输入 CSV 文件路径 | 对应的 `07_data_templates/*.csv` |
| `--response` | 响应变量列名 | `response` |
| `--outdir` | 输出目录 | 未指定时沿用 `08_outputs/tables`、`figures`、`reports` |
| `--prefix` | 输出文件名前缀 | 各脚本内置默认前缀 |

参数支持两种写法：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/02_screening_analysis.R --data DOE_Research_Methods/07_data_templates/screening_data_template.csv --response response --outdir DOE_Research_Methods/08_outputs/screening --prefix screening_demo
Rscript DOE_Research_Methods/06_R_scripts/02_screening_analysis.R --data=DOE_Research_Methods/07_data_templates/screening_data_template.csv --response=response --outdir=DOE_Research_Methods/08_outputs/screening --prefix=screening_demo
```

### 使用模板数据

不提供参数时，脚本会使用默认模板数据：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/02_screening_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/03_factorial_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/04_rsm_analysis.R
Rscript DOE_Research_Methods/06_R_scripts/05_robustness_analysis.R
```

### 使用案例数据

案例数据路径：

```powershell
DOE_Research_Methods/05_case_studies/case_data/case1_screening_simulated_data.csv
DOE_Research_Methods/05_case_studies/case_data/case2_rsm_simulated_data.csv
DOE_Research_Methods/05_case_studies/case_data/case3_robustness_simulated_data.csv
```

案例运行示例：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/02_screening_analysis.R --data DOE_Research_Methods/05_case_studies/case_data/case1_screening_simulated_data.csv --response response_yield --outdir DOE_Research_Methods/08_outputs/case1_screening --prefix case1_screening

Rscript DOE_Research_Methods/06_R_scripts/03_factorial_analysis.R --data DOE_Research_Methods/05_case_studies/case_data/case1_screening_simulated_data.csv --response response_yield --outdir DOE_Research_Methods/08_outputs/case1_factorial --prefix case1_factorial

Rscript DOE_Research_Methods/06_R_scripts/04_rsm_analysis.R --data DOE_Research_Methods/05_case_studies/case_data/case2_rsm_simulated_data.csv --response response_activity --outdir DOE_Research_Methods/08_outputs/case2_rsm --prefix case2_rsm

Rscript DOE_Research_Methods/06_R_scripts/05_robustness_analysis.R --data DOE_Research_Methods/05_case_studies/case_data/case3_robustness_simulated_data.csv --response response_activity --outdir DOE_Research_Methods/08_outputs/case3_robustness --prefix case3_robustness
```

### 使用真实数据

真实数据建议先整理为模板列结构：

- 筛选/因子设计：至少包含 `batch`、响应列和多个数值型因素列；
- 响应面设计：至少包含 `x1`、`x2`、`x3` 和响应列；
- 稳健性研究：至少包含 `temperature_shift`、`pH_shift`、`noise_condition`、`replicate` 和响应列。

然后用 `--data` 指向真实 CSV，用 `--response` 指定响应变量列名即可。

## 自动生成报告

项目已提供自动报告生成脚本：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/07_generate_report.R
```

该脚本会先根据 `--type` 自动调用对应分析脚本，生成统计表、图形和解释文本，然后把这些结果整合到 R Markdown 报告模板中。

### 支持的报告类型

| `--type` | 对应分析脚本 | 报告模板 | 适用场景 |
|---|---|---|---|
| `screening` | `02_screening_analysis.R` | `templates/screening_report.Rmd` | 因素筛选 |
| `rsm` | `04_rsm_analysis.R` | `templates/rsm_report.Rmd` | 响应面优化 |
| `robustness` | `05_robustness_analysis.R` | `templates/robustness_report.Rmd` | 稳健性研究 |

### 命令行参数

| 参数 | 说明 | 示例 |
|---|---|---|
| `--type` | 报告类型：`screening`、`rsm`、`robustness` | `--type rsm` |
| `--data` | 输入 CSV 文件路径；不填则使用对应模板数据 | `--data DOE_Research_Methods/05_case_studies/case_data/case2_rsm_simulated_data.csv` |
| `--response` | 响应变量列名 | `--response response_activity` |
| `--outdir` | 报告和分析产物输出目录 | `--outdir DOE_Research_Methods/08_outputs/reports/case2_rsm_report` |
| `--format` | 报告格式：`html` 或 `docx` | `--format html` |

### 示例命令

生成筛选设计 HTML 报告：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/07_generate_report.R --type screening --data DOE_Research_Methods/05_case_studies/case_data/case1_screening_simulated_data.csv --response response_yield --outdir DOE_Research_Methods/08_outputs/reports/case1_screening_report --format html
```

生成响应面优化 HTML 报告：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/07_generate_report.R --type rsm --data DOE_Research_Methods/05_case_studies/case_data/case2_rsm_simulated_data.csv --response response_activity --outdir DOE_Research_Methods/08_outputs/reports/case2_rsm_report --format html
```

生成稳健性研究 HTML 报告：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/07_generate_report.R --type robustness --data DOE_Research_Methods/05_case_studies/case_data/case3_robustness_simulated_data.csv --response response_activity --outdir DOE_Research_Methods/08_outputs/reports/case3_robustness_report --format html
```

### 输出结构

若 `--outdir` 指定为 `DOE_Research_Methods/08_outputs/reports/case2_rsm_report`，输出结构通常为：

```text
case2_rsm_report/
├─ rsm_doe_report.html
└─ analysis_outputs/
   ├─ rsm_auto_anova.csv
   ├─ rsm_auto_coefficients.csv
   ├─ rsm_auto_model_fit_metrics.csv
   ├─ rsm_auto_lack_of_fit_test.csv
   ├─ rsm_auto_residual_diagnostics.png
   ├─ rsm_auto_contour_x1_x2.png
   ├─ rsm_auto_3d_surface_x1_x2.png
   └─ rsm_auto_interpretation.txt
```

### 依赖说明

自动报告脚本需要 `rmarkdown` 包。可先运行：

```powershell
Rscript DOE_Research_Methods/06_R_scripts/00_install_packages.R
```

HTML 与 docx 报告的依赖边界如下：

| 输出格式 | Pandoc 依赖 | 当前承诺 |
|---|---|---|
| `--format html` | 不强制依赖。未检测到 Pandoc 时，会使用脚本内置轻量 HTML 渲染器生成报告。 | 可直接生成 HTML 报告 |
| `--format docx` | 必须安装 Pandoc。 | 未检测到 Pandoc 时不承诺生成 docx，会停止并提示安装 Pandoc 或改用 HTML |

因此，若运行环境未检测到 Pandoc，默认只承诺 HTML 报告可生成；Word/docx 报告应在安装 Pandoc 后再测试和使用。

## 结论写作原则

DOE 报告应始终回答三个问题：

- 研发问题是什么，为什么这个设计能回答它；
- 数据进入了什么统计模型，模型是否可靠；
- 统计结果如何转化为研发决策，以及下一步实验是什么。

不要只报告 p 值。应同时报告效应大小、方向、置信区间或预测区间、诊断结果、研发可解释性和确认实验建议。

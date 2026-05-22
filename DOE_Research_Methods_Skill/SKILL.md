---
name: doe-research-methods
description: Help plan DOE studies, choose experimental designs, analyze DOE data with R, interpret DOE statistics, and generate R&D-style DOE reports.
---

# DOE Research Methods

Use this skill to help users plan DOE studies, analyze DOE data, interpret statistical results, and generate R&D-style DOE reports. Reuse the bundled resources and R scripts; do not invent a new DOE workflow when the existing one fits.

## 1. 适用场景

- 因素筛选：从多个候选因素中识别优先关注因素。
- 因子设计：分析主效应、交互作用和可能的别名/混杂风险。
- 响应面优化：建立二次模型，寻找推荐条件或设计空间内的最优区域。
- 稳健性研究：评价小范围扰动、噪声条件、CV 和接受标准。
- 确认实验：把 DOE 结论转化为确认实验方案和判断标准。
- DOE 数据统计解释：解释 ANOVA、回归系数、残差诊断、失拟检验和模型可靠性。
- 自动生成 DOE 报告：优先生成 HTML 报告；docx/Word 需要 Pandoc。

## 2. 输入要求

用户至少需要提供：

- 研究目标；
- 因素名称；
- 因素水平；
- 响应变量；
- 是否已有实验数据；
- 希望输出设计矩阵、统计分析代码还是完整报告。

若信息不足，先补齐研究目标、因素/水平和响应变量。已有数据时，确认 CSV 是否符合模板列名和数据结构要求。

## 3. 工作流程

1. 判断研究目标：筛选、因子设计、响应面优化、稳健性研究或确认实验。
2. 推荐 DOE 设计：参考 `resources/DOE_方法选择表.md`。
3. 生成因素与水平表：明确连续/分类因素、编码水平、噪声因素和响应变量。
4. 生成或检查设计矩阵：必要时调用 `scripts/R_scripts/01_generate_design_matrix.R`。
5. 选择统计模型：根据设计类型选择主效应、交互模型、二次响应面模型或稳健性模型。
6. 调用 R 分析脚本：优先复用 `scripts/R_scripts/` 中的脚本。
7. 输出统计表和图形：ANOVA、系数表、效应图、交互图、响应面图、残差诊断图等。
8. 解释统计结果：结合 `resources/DOE统计判断清单.md`。
9. 给出确认实验建议：参考 `resources/确认实验设计与判断.md`。
10. 必要时生成 HTML 报告：调用 `scripts/R_scripts/07_generate_report.R --format html`。

## 4. 统计分析规则

- 筛选设计重点关注主效应、效应方向和混杂风险。
- 因子设计重点关注主效应和交互作用。
- 响应面重点关注一次项、二次项、交互项、失拟检验和残差诊断。
- 稳健性研究重点关注小范围扰动、CV、方差分析和接受标准。
- 不能只根据 P 值下结论。
- 必须结合模型可靠性、残差诊断、研发意义和确认实验判断。
- 只在设计空间内解释和预测，不把探索性筛选结论写成最终工艺结论。

## 5. R 脚本调用规则

从 Skill 根目录运行。首次使用建议先安装/检查依赖：

```powershell
Rscript scripts/R_scripts/00_install_packages.R
```

筛选设计分析：

```powershell
Rscript scripts/R_scripts/02_screening_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/screening_example --prefix screening_example
```

因子设计分析：

```powershell
Rscript scripts/R_scripts/03_factorial_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/factorial_example --prefix factorial_example
```

响应面分析：

```powershell
Rscript scripts/R_scripts/04_rsm_analysis.R --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/rsm_example --prefix rsm_example
```

稳健性分析：

```powershell
Rscript scripts/R_scripts/05_robustness_analysis.R --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/robustness_example --prefix robustness_example
```

自动生成 HTML 报告：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type screening --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/reports/screening_example --format html
Rscript scripts/R_scripts/07_generate_report.R --type rsm --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/rsm_example --format html
Rscript scripts/R_scripts/07_generate_report.R --type robustness --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/robustness_example --format html
```

默认模板数据位于 `scripts/07_data_templates/`，示例案例数据位于 `examples/`。报告模板主副本位于 `scripts/templates/`；为保持原 R 脚本不变，也保留一份运行兼容副本在 `scripts/R_scripts/templates/`。

## 6. 输出格式

Skill 应能帮助用户输出：

- DOE 方法选择建议；
- 因素与水平表；
- 设计矩阵；
- R 分析命令；
- 统计结果解释；
- 确认实验建议；
- 研发报告式结论；
- HTML 分析报告。

## 7. 限制说明

- HTML 报告作为默认可用输出。
- docx/Word 报告需要 Pandoc；未检测到 Pandoc 时只承诺 HTML。
- `09_R_library/` 不随 Skill 分发，运行 `00_install_packages.R` 后可在本地自动生成。
- `08_outputs/` 不作为源码内容分发，运行脚本后可在 `scripts/08_outputs/` 自动生成。
- 用户真实数据必须符合模板列名和数据结构要求。
- 不要重写已通过测试的 R 脚本；如需调整，优先通过命令行参数、示例数据或资源文档解决。


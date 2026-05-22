# Skill 封装报告

生成日期：2026-05-22

## 1. Skill 包含的文件

已新建目录：

```text
DOE_Research_Methods_Skill/
```

核心文件：

- `SKILL.md`：Codex Skill 主说明，包含指定 YAML front matter、适用场景、输入要求、工作流程、统计分析规则、R 脚本调用规则、输出格式和限制说明。
- `README.md`：复用稳定版 `DOE_Research_Methods/README.md`。

资源文件：

- `resources/DOE_方法选择表.md`
- `resources/DOE统计判断清单.md`
- `resources/确认实验设计与判断.md`
- `resources/示例数据说明.md`
- `resources/Pandoc依赖说明.md`

R 脚本与模板：

- `scripts/R_scripts/00_install_packages.R`
- `scripts/R_scripts/01_generate_design_matrix.R`
- `scripts/R_scripts/02_screening_analysis.R`
- `scripts/R_scripts/03_factorial_analysis.R`
- `scripts/R_scripts/04_rsm_analysis.R`
- `scripts/R_scripts/05_robustness_analysis.R`
- `scripts/R_scripts/06_plot_doe_figures.R`
- `scripts/R_scripts/07_generate_report.R`
- `scripts/R_scripts/functions/`
- `scripts/templates/screening_report.Rmd`
- `scripts/templates/rsm_report.Rmd`
- `scripts/templates/robustness_report.Rmd`

示例数据：

- `examples/screening_example/`
- `examples/rsm_example/`
- `examples/robustness_example/`

测试说明：

- `tests/test_skill_workflow.md`

为保持原 R 脚本不重写，还保留了两个运行兼容目录：

- `scripts/07_data_templates/`：供脚本默认模板数据路径使用。
- `scripts/R_scripts/templates/`：供 `07_generate_report.R` 按原路径查找模板。

## 2. 未纳入 Skill 的文件

未纳入以下内容：

- `DOE_Research_Methods/09_R_library/`
- `DOE_Research_Methods/08_outputs/` 的完整历史运行结果
- `08_outputs/refactor_test/`
- `08_outputs/system_check/`
- 原项目中的历史优化报告和检查报告
- `05_case_studies/case_data/` 中已生成的 ANOVA、回归系数、最优点等结果表

Skill 只保留必要示例输入数据、设计矩阵、核心判断文档、R 脚本和报告模板。

## 3. 如何运行 Skill 中的 R 脚本

从 `DOE_Research_Methods_Skill/` 根目录运行：

```powershell
Rscript scripts/R_scripts/00_install_packages.R
```

筛选设计：

```powershell
Rscript scripts/R_scripts/02_screening_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/screening_example --prefix screening_example
```

因子设计：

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

## 4. 如何生成 HTML 报告

HTML 是本 Skill 默认承诺的报告格式。示例：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type screening --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/reports/screening_example --format html
```

响应面和稳健性报告可分别使用：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type rsm --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/rsm_example --format html
Rscript scripts/R_scripts/07_generate_report.R --type robustness --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/robustness_example --format html
```

## 5. docx 报告依赖条件

docx/Word 报告必须依赖 Pandoc。若未检测到 Pandoc：

- HTML 报告仍可通过内置轻量渲染器生成；
- `--format docx` 不应承诺成功；
- 应提示用户安装 Pandoc 后再生成 Word 报告。

Pandoc 说明已写入：

```text
resources/Pandoc依赖说明.md
```

## 6. 如何测试 Skill

测试流程已写入：

```text
tests/test_skill_workflow.md
```

基础校验结果：

- `SKILL.md` YAML front matter 已通过手工校验；
- `name` 为 `doe-research-methods`；
- `description` 与用户指定内容一致；
- 未发现 `09_R_library/`、完整 `08_outputs/`、`refactor_test/` 或 `system_check/` 被纳入 Skill 包；
- 使用原项目本地 R 包库做路径 smoke test，`07_generate_report.R --type screening --format html` 在新 Skill 目录下运行通过；
- smoke test 产生的 `scripts/08_outputs/` 和 `scripts/09_R_library/` 已清理。

说明：`skill-creator` 的 `quick_validate.py` 在当前默认 Python 环境中因缺少 `yaml` 模块未能执行；已使用等价手工校验确认 front matter 格式和字段。

## 7. 是否建议进入 Skill 自测阶段

建议：可以进入 Skill 自测阶段。

理由：

- Skill 目录结构已建立；
- 核心 R 脚本原样复用，未重写已通过测试的统计逻辑；
- 必要资源、示例数据和模板已随 Skill 分发；
- `09_R_library/` 和历史 `08_outputs/` 未纳入；
- HTML 报告路径已通过 smoke test；
- docx/Pandoc 依赖边界已明确写入 Skill 文档。


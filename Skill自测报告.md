# Skill 自测报告

生成日期：2026-05-22

自测对象：

```text
DOE_Research_Methods_Skill/
```

## 1. 总体结论

`DOE_Research_Methods_Skill` 可以进入下一轮实际使用自测。Skill 已能覆盖因素筛选、响应面优化和稳健性验证三类核心 DOE 请求，并能给出设计建议、因素与水平表、数据结构、R 脚本命令、统计解释框架、确认实验建议和 HTML 报告生成路径。

本轮发现 `README.md` 保留了原项目路径说明，已在 README 顶部补充 “Skill 包运行提示”，说明原项目路径与 Skill 包路径的对应关系，避免用户在 Skill 包内运行时使用错误路径。

## 2. Skill 基础检查

| 检查项 | 结果 | 说明 |
|---|---|---|
| `SKILL.md` 是否包含 `name` | 通过 | `name: doe-research-methods` |
| `SKILL.md` 是否包含 `description` | 通过 | 与指定英文描述一致 |
| README 是否能指导用户使用 | 通过 | 已补充 Skill 包路径提示；原 README 主体仍保留方法、脚本、报告和依赖说明 |
| `scripts/` 是否只保留必要脚本 | 通过 | 保留 8 个 R 脚本、`functions/`、报告模板和模板数据兼容目录 |
| `examples/` 是否包含可运行示例 | 通过 | 包含 screening、rsm、robustness 三类示例数据和设计矩阵 |
| 是否错误纳入 `09_R_library/` | 通过 | 未纳入；自测临时生成后已清理 |
| 是否错误纳入大量 `08_outputs/` 历史输出 | 通过 | 未纳入；自测临时生成后已清理 |
| docx 是否说明需要 Pandoc | 通过 | `SKILL.md`、`README.md`、`resources/Pandoc依赖说明.md` 均已说明 |

Pandoc 检测结果：

```text
rmarkdown::pandoc_available() = FALSE
```

因此当前环境默认只承诺 HTML 报告；docx/Word 报告需要安装 Pandoc 后再测试。

## 3. 模拟请求 1：6 个因素的筛选实验

模拟用户请求：

```text
我有 6 个候选因素，想先筛选哪些因素影响响应变量。
```

Skill 应输出能力检查：

| 输出项 | 自测结果 |
|---|---|
| 推荐 DOE 设计 | 推荐 Plackett-Burman 或部分因子设计；若资源允许，可用 2 水平部分因子设计并关注别名结构 |
| 因素与水平表 | 能输出 6 个因素的低/高水平表，例如 `A_temperature`、`B_time`、`C_pH`、`D_concentration`、`E_speed`、`F_additive` |
| 所需数据结构 | 至少包含 `run_order`、`batch`、响应列、6 个数值型二水平因素列 |
| 推荐 R 脚本 | `scripts/R_scripts/02_screening_analysis.R`；需要交互项/因子设计解释时可补充 `03_factorial_analysis.R` |
| 示例运行命令 | 已在 `SKILL.md` 给出，实际运行通过 |
| 统计结果解释框架 | 关注主效应大小、方向、效应排序、混杂风险和下一轮确认 |
| 确认实验建议 | 对保留因素做确认实验或折叠设计，不把筛选结论直接写成最终工艺结论 |
| HTML 报告 | 可生成 `--type screening --format html` |

实际运行命令：

```powershell
Rscript scripts/R_scripts/02_screening_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/selftest_screening --prefix selftest_screening
```

运行结果：通过。示例数据包含 6 个因素，脚本识别并建模：

```text
response_yield ~ A_temperature + B_time + C_pH + D_concentration + E_speed + F_additive + batch
```

HTML 报告命令：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type screening --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/selftest_reports/screening --format html
```

运行结果：通过。

## 4. 模拟请求 2：3 个关键因素的响应面优化

模拟用户请求：

```text
我已经筛出了 3 个关键连续因素，想做响应面优化并找推荐条件。
```

Skill 应输出能力检查：

| 输出项 | 自测结果 |
|---|---|
| 推荐 DOE 设计 | 推荐 RSM；具体设计可选 CCD 或 Box-Behnken，取决于极端条件是否可接受 |
| 因素与水平表 | 能输出 `x1`、`x2`、`x3` 的低/中/高编码水平和真实实验水平 |
| 所需数据结构 | 至少包含 `run_order`、`x1`、`x2`、`x3`、响应列；可包含真实条件列 |
| 推荐 R 脚本 | `scripts/R_scripts/04_rsm_analysis.R` |
| 示例运行命令 | 已在 `SKILL.md` 给出，实际运行通过 |
| 统计结果解释框架 | 关注一次项、交互项、二次项、模型 R²、调整 R²、失拟检验、残差诊断和最优点是否在设计空间内 |
| 确认实验建议 | 在预测最优点及邻近条件做重复确认，比较预测值、实测均值和预测区间 |
| HTML 报告 | 可生成 `--type rsm --format html` |

实际运行命令：

```powershell
Rscript scripts/R_scripts/04_rsm_analysis.R --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/selftest_rsm --prefix selftest_rsm
```

运行结果：通过。脚本输出二次模型指标、失拟检验、预测最优编码条件、等高线图、3D 响应面图和残差诊断图。

HTML 报告命令：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type rsm --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/selftest_reports/rsm --format html
```

运行结果：通过。

## 5. 模拟请求 3：最优条件后的稳健性验证

模拟用户请求：

```text
我已有最优条件，想验证小范围工艺波动和噪声条件下是否稳健。
```

Skill 应输出能力检查：

| 输出项 | 自测结果 |
|---|---|
| 推荐 DOE 设计 | 推荐稳健性设计或 Taguchi/噪声挑战设计；重点覆盖关键控制因子小范围扰动和噪声条件 |
| 因素与水平表 | 能输出 `temperature_shift`、`pH_shift` 等控制因子扰动水平，以及 `noise_condition` 噪声条件 |
| 所需数据结构 | 至少包含 `run_order`、`temperature_shift`、`pH_shift`、`noise_condition`、`replicate`、响应列 |
| 推荐 R 脚本 | `scripts/R_scripts/05_robustness_analysis.R` |
| 示例运行命令 | 已在 `SKILL.md` 给出，实际运行通过 |
| 统计结果解释框架 | 关注均值、标准差、CV、规格下限、噪声条件效应、ANOVA 和接受标准 |
| 确认实验建议 | 对推荐稳健条件做跨批次、跨日期、跨设备或跨操作者确认 |
| HTML 报告 | 可生成 `--type robustness --format html` |

实际运行命令：

```powershell
Rscript scripts/R_scripts/05_robustness_analysis.R --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/selftest_robustness --prefix selftest_robustness
```

运行结果：通过。脚本输出条件均值、CV、噪声条件汇总、均值模型 ANOVA、稳健候选条件和解释提示。

HTML 报告命令：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type robustness --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/selftest_reports/robustness --format html
```

运行结果：通过。

## 6. 实际命令测试汇总

| 命令类别 | 结果 |
|---|---|
| `Rscript scripts/R_scripts/00_install_packages.R` | 通过 |
| `02_screening_analysis.R` 示例数据 | 通过 |
| `04_rsm_analysis.R` 示例数据 | 通过 |
| `05_robustness_analysis.R` 示例数据 | 通过 |
| `07_generate_report.R --type screening --format html` | 通过 |
| `07_generate_report.R --type rsm --format html` | 通过 |
| `07_generate_report.R --type robustness --format html` | 通过 |

说明：

- 自测使用原项目本地 R 包库作为 `R_LIBS_USER`，避免重新下载依赖；
- 脚本仍会在 Skill 内临时创建 `scripts/09_R_library/` 和 `scripts/08_outputs/`；
- 自测结束后已删除上述临时目录，Skill 包保持干净；
- `Registered S3 method overwritten by 'DoE.base'` 和 `null device 1` 为非阻断提示。

## 7. 文件纳入边界检查

`scripts/R_scripts/` 当前包含必要脚本：

```text
00_install_packages.R
01_generate_design_matrix.R
02_screening_analysis.R
03_factorial_analysis.R
04_rsm_analysis.R
05_robustness_analysis.R
06_plot_doe_figures.R
07_generate_report.R
functions/
templates/
```

`examples/` 当前包含三类可运行示例：

```text
examples/screening_example/
examples/rsm_example/
examples/robustness_example/
```

未发现以下目录残留：

```text
09_R_library/
08_outputs/
refactor_test/
system_check/
```

## 8. 自测结论

结论：自测通过，建议进入真实用户任务试用阶段。

建议下一步：

1. 用 1-2 组真实 DOE CSV 数据测试列名兼容性；
2. 若需要 Word 报告，先安装 Pandoc 并单独测试 `--format docx`；
3. 若将 Skill 安装到 Codex skills 目录，保持不携带 `scripts/08_outputs/` 和 `scripts/09_R_library/`。


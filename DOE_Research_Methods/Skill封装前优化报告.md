# Skill 封装前优化报告

生成日期：2026-05-22

## 1. 本轮优化目标

本轮按《第二轮优化总检查报告.md》中“仍存在的问题”和“封装前建议完成三件小事”进行封装前收口，重点是清理临时输出、同步 README、明确 Pandoc 依赖，并对 R 脚本做低风险工程优化。未扩展新的 DOE 方法，未重写现有统计分析逻辑。

## 2. 修改文件

| 文件 | 修改内容 |
|---|---|
| `README.md` | 同步项目目录树，补充 `07_generate_report.R`、`functions/`、`templates/`、自动报告模板说明、`08_outputs/` 分发建议，以及 HTML/docx 报告依赖差异。 |
| `.gitignore` | 保持生成输出默认忽略，同时允许保留 `08_outputs/README.md` 作为输出结构说明。 |
| `06_R_scripts/functions/cli_utils.R` | 新增通用 `doe_get_script_dir()` 和 `doe_parse_cli_args()`，减少多个脚本中的重复定义。 |
| `06_R_scripts/00_install_packages.R` | 改为加载 `cli_utils.R`；普通安装状态提示改为 `cat()` 输出。 |
| `06_R_scripts/01_generate_design_matrix.R` | 改为加载 `cli_utils.R`，复用脚本路径解析。 |
| `06_R_scripts/02_screening_analysis.R` | 移除重复的 `get_script_dir()`、`parse_cli_args()` 和未使用的本地路径解析函数，改用公共 CLI 工具。 |
| `06_R_scripts/03_factorial_analysis.R` | 同步公共 CLI 工具；普通非阻断提示改为 `cat()`。 |
| `06_R_scripts/04_rsm_analysis.R` | 同步公共 CLI 工具，保留原有分析逻辑。 |
| `06_R_scripts/05_robustness_analysis.R` | 同步公共 CLI 工具，保留原有分析逻辑。 |
| `06_R_scripts/06_plot_doe_figures.R` | 同步公共脚本路径工具。 |
| `06_R_scripts/07_generate_report.R` | 同步公共 CLI 工具；普通运行提示和 Pandoc/HTML 降级提示改为 `cat()` 输出，减少 PowerShell 将 stderr 误判为错误的情况。 |
| `08_outputs/README.md` | 新增输出目录说明，提示封装 Skill 时不建议分发完整运行产物。 |

## 3. 输出目录清理

已删除的临时测试目录：

- `08_outputs/refactor_test/`
- `08_outputs/system_check/`

保留的输出目录和说明：

- `08_outputs/case1_factorial/`
- `08_outputs/case1_screening/`
- `08_outputs/case2_rsm/`
- `08_outputs/case3_robustness/`
- `08_outputs/design_matrices/`
- `08_outputs/figures/`
- `08_outputs/reports/`
- `08_outputs/tables/`
- `08_outputs/README.md`

封装建议：不建议随 Skill 分发完整 `08_outputs/`。需要示例时，应优先保留 README 中的输出结构和可复现命令，由用户运行脚本重新生成结果。

## 4. README 同步状态

README 已同步以下内容：

- 项目目录树已展开 `06_R_scripts/07_generate_report.R`；
- 已列出 `06_R_scripts/functions/` 和 `06_R_scripts/templates/`；
- 已说明自动报告模板对应关系；
- 已说明 `08_outputs/` 是可重建运行产物，不建议随 Skill 源码分发；
- 已明确 HTML 与 docx 报告的依赖差异。

结论：README 已完成封装前同步。

## 5. Pandoc 依赖说明

当前环境检测结果：

```text
rmarkdown::pandoc_available() = FALSE
```

README 中已明确：

- HTML 报告可直接生成；
- 未检测到 Pandoc 时，HTML 会使用脚本内置轻量渲染器生成；
- docx/Word 报告必须安装 Pandoc；
- 若未检测到 Pandoc，默认只承诺 HTML 报告，不承诺 docx。

结论：Pandoc 依赖已说明清楚。

## 6. R 脚本测试结果

测试工作目录：

```text
D:\onedrive_xiang\OneDrive\Skills_Agent\DOE\DOE_Research_Methods
```

| 序号 | 命令 | 结果 |
|---:|---|---|
| 1 | `Rscript 06_R_scripts/00_install_packages.R` | 通过 |
| 2 | `Rscript 06_R_scripts/02_screening_analysis.R` | 通过 |
| 3 | `Rscript 06_R_scripts/03_factorial_analysis.R` | 通过 |
| 4 | `Rscript 06_R_scripts/04_rsm_analysis.R` | 通过 |
| 5 | `Rscript 06_R_scripts/05_robustness_analysis.R` | 通过 |
| 6 | `Rscript 06_R_scripts/07_generate_report.R --type screening` | 通过 |
| 7 | `Rscript 06_R_scripts/07_generate_report.R --type rsm` | 通过 |
| 8 | `Rscript 06_R_scripts/07_generate_report.R --type robustness` | 通过 |

说明：

- 三类自动报告均成功生成 HTML；
- 当前未检测到 Pandoc，因此自动报告按预期使用内置 HTML 渲染器；
- `Registered S3 method overwritten by 'DoE.base'` 和 `null device 1` 属于 R 包或图形设备提示，不影响退出码和输出结果。

结论：指定 R 脚本测试全部通过。

## 7. 是否建议进入 Skill 封装阶段

建议：可以正式进入 Skill 封装阶段。

理由：

- 方法知识库、案例数据、R 脚本和自动报告模板已成体系；
- README 已与当前目录结构和报告能力同步；
- 临时测试输出已清理，`08_outputs/` 分发边界已明确；
- Pandoc/docx 依赖边界已写入 README；
- 公共 CLI 工具已抽取，脚本重复度降低；
- 指定核心脚本和三类自动 HTML 报告均已运行通过。

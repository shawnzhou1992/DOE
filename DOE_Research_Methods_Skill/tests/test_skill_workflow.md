# DOE Research Methods Skill 自测流程

从 `DOE_Research_Methods_Skill/` 根目录运行以下命令。

## 1. 检查 R 包

```powershell
Rscript scripts/R_scripts/00_install_packages.R
```

预期结果：

- 退出码为 0；
- 缺失 R 包会安装到 `scripts/09_R_library/`；
- 生成的本地包库不应纳入 Skill 源码分发。

## 2. 运行三类核心分析

```powershell
Rscript scripts/R_scripts/02_screening_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/screening_example --prefix screening_example
Rscript scripts/R_scripts/03_factorial_analysis.R --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/factorial_example --prefix factorial_example
Rscript scripts/R_scripts/04_rsm_analysis.R --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/rsm_example --prefix rsm_example
Rscript scripts/R_scripts/05_robustness_analysis.R --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/robustness_example --prefix robustness_example
```

预期结果：

- 退出码均为 0；
- `scripts/08_outputs/` 下生成统计表、图形和解释文本；
- `scripts/08_outputs/` 不应作为 Skill 源码内容分发。

## 3. 生成 HTML 报告

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type screening --data examples/screening_example/case1_screening_simulated_data.csv --response response_yield --outdir scripts/08_outputs/reports/screening_example --format html
Rscript scripts/R_scripts/07_generate_report.R --type rsm --data examples/rsm_example/case2_rsm_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/rsm_example --format html
Rscript scripts/R_scripts/07_generate_report.R --type robustness --data examples/robustness_example/case3_robustness_simulated_data.csv --response response_activity --outdir scripts/08_outputs/reports/robustness_example --format html
```

预期结果：

- 三个 HTML 报告均生成成功；
- 未安装 Pandoc 时，应使用内置轻量 HTML 渲染器；
- docx/Word 报告只在 Pandoc 可用时测试。

## 4. 清理生成产物

自测结束后，如需保持 Skill 包干净，可删除：

```powershell
Remove-Item -LiteralPath scripts/08_outputs -Recurse -Force
Remove-Item -LiteralPath scripts/09_R_library -Recurse -Force
```

只删除当前 Skill 目录下的运行产物，不要删除源项目文件。


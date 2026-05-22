# 08_outputs 说明

`08_outputs/` 是 R 脚本的默认运行产物目录，用于保存设计矩阵、统计表、图形、解释文本和自动报告。

封装 Codex Skill 时不建议随包分发完整 `08_outputs/`，因为其中内容会随本机 R 版本、包版本、运行时间和测试输入变化。需要示例时，建议保留 README 中的输出结构说明，并通过以下命令重新生成：

```powershell
Rscript 06_R_scripts/02_screening_analysis.R
Rscript 06_R_scripts/04_rsm_analysis.R
Rscript 06_R_scripts/05_robustness_analysis.R
Rscript 06_R_scripts/07_generate_report.R --type screening
```

已清理的临时测试目录不应作为 Skill 内容分发；脚本会在需要时自动重建标准输出目录。

# Pandoc 依赖说明

本 Skill 默认承诺生成 HTML 报告。docx/Word 报告依赖系统级 Pandoc。

## 1. HTML 报告

HTML 报告可直接作为默认输出：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type screening --format html
```

若未检测到 Pandoc，`07_generate_report.R` 会使用内置轻量 HTML 渲染器生成报告。

## 2. docx/Word 报告

docx/Word 报告必须安装 Pandoc。未检测到 Pandoc 时，脚本会停止并提示改用 HTML 或安装 Pandoc。

示例命令：

```powershell
Rscript scripts/R_scripts/07_generate_report.R --type rsm --format docx
```

该命令只有在 Pandoc 可用时才应承诺成功。

## 3. 检测 Pandoc

从 Skill 根目录运行：

```powershell
Rscript -e ".libPaths(unique(c(normalizePath('scripts/09_R_library', winslash='/', mustWork=FALSE), .libPaths()))); cat(rmarkdown::pandoc_available())"
```

返回 `TRUE` 表示可生成标准 R Markdown HTML 或 docx；返回 `FALSE` 时默认只承诺 HTML。

## 4. 分发边界

- `09_R_library/` 不随 Skill 分发。
- `08_outputs/` 不随 Skill 分发。
- 安装 R 包和生成报告输出都应在用户本地运行时完成。


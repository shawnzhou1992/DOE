# 00_install_packages.R
# 输入数据格式：
#   本脚本不读取实验数据。它用于检查、安装并加载 DOE 分析所需 R 包。
# 输出：
#   1) DOE_Research_Methods/08_outputs/tables/package_status.csv
#   2) DOE_Research_Methods/08_outputs/reports/R_environment_info.txt
#   3) 控制台打印当前 R 环境信息

script_file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
script_dir <- if (length(script_file_arg) > 0) {
  dirname(normalizePath(sub("^--file=", "", script_file_arg[1]), winslash = "/", mustWork = TRUE))
} else if (basename(getwd()) == "06_R_scripts") {
  normalizePath(getwd(), winslash = "/")
} else if (dir.exists(file.path(getwd(), "DOE_Research_Methods", "06_R_scripts"))) {
  normalizePath(file.path(getwd(), "DOE_Research_Methods", "06_R_scripts"), winslash = "/")
} else {
  normalizePath(file.path(getwd(), "06_R_scripts"), winslash = "/", mustWork = FALSE)
}
source(file.path(script_dir, "functions", "cli_utils.R"), encoding = "UTF-8")

script_dir <- doe_get_script_dir()
project_dir <- normalizePath(file.path(script_dir, ".."), winslash = "/", mustWork = FALSE)
output_dir <- file.path(project_dir, "08_outputs")
table_dir <- file.path(output_dir, "tables")
report_dir <- file.path(output_dir, "reports")
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)

# 使用项目内本地 R 包库，避免 Windows 系统 R 安装目录无写入权限。
local_lib <- file.path(project_dir, "09_R_library")
dir.create(local_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(unique(c(normalizePath(local_lib, winslash = "/", mustWork = FALSE), .libPaths())))

# DOE 分析常用包。tidyverse 用于数据整理和绘图，FrF2/DoE.base/rsm 用于设计矩阵，
# car 用于 Type II/III ANOVA；模型表格整理使用脚本内置函数，减少额外依赖。
required_packages <- c(
  "colorspace",
  "ggplot2",
  "dplyr",
  "tidyr",
  "DoE.base",
  "FrF2",
  "rsm",
  "car",
  "gridExtra",
  "rmarkdown"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  cat("需要安装以下 R 包：", paste(missing_packages, collapse = ", "), "\n", sep = "")
  install.packages(
    missing_packages,
    lib = local_lib,
    repos = "https://cloud.r-project.org",
    dependencies = c("Depends", "Imports", "LinkingTo")
  )
} else {
  cat("所有 DOE 分析包均已安装。\n")
}

# 加载包并记录是否成功。
package_status <- data.frame(
  package = required_packages,
  installed = vapply(required_packages, requireNamespace, logical(1), quietly = TRUE),
  loaded = FALSE,
  stringsAsFactors = FALSE
)

for (pkg in required_packages) {
  package_status$loaded[package_status$package == pkg] <-
    suppressPackageStartupMessages(require(pkg, character.only = TRUE))
}

write.csv(package_status, file.path(table_dir, "package_status.csv"), row.names = FALSE)

# 输出当前 R 环境信息，便于分析报告追溯。
env_info <- capture.output({
  cat("DOE R 环境信息\n")
  cat("生成时间：", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
  cat("R 版本：", R.version.string, "\n")
  cat("工作目录：", getwd(), "\n")
  cat("项目目录：", project_dir, "\n\n")
  cat("本地 R 包库：", local_lib, "\n\n")
  cat("包状态：\n")
  print(package_status)
  cat("\nSession info：\n")
  print(sessionInfo())
})

writeLines(env_info, file.path(report_dir, "R_environment_info.txt"), useBytes = TRUE)
cat(paste(env_info, collapse = "\n"))
cat("\n\n包检查和环境信息输出完成。\n")

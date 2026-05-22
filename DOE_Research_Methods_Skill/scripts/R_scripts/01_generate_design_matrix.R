# 01_generate_design_matrix.R
# 输入数据格式：
#   本脚本不需要输入实验数据。用户可在脚本中修改 factor_names、水平数和运行数。
# 输出：
#   1) 全因子设计矩阵 CSV
#   2) 部分因子设计矩阵 CSV
#   3) Plackett-Burman 类型筛选设计矩阵 CSV
#   4) CCD 响应面设计矩阵 CSV
#   5) DOE_Research_Methods/08_outputs/reports/design_matrix_generation_notes.txt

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

ensure_packages <- function(packages) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0) {
    install.packages(missing, lib = local_lib, repos = "https://cloud.r-project.org", dependencies = c("Depends", "Imports", "LinkingTo"))
  }
  invisible(lapply(packages, function(pkg) {
    suppressPackageStartupMessages(library(pkg, character.only = TRUE))
  }))
}

script_dir <- doe_get_script_dir()
project_dir <- normalizePath(file.path(script_dir, ".."), winslash = "/", mustWork = FALSE)
local_lib <- file.path(project_dir, "09_R_library")
dir.create(local_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(unique(c(normalizePath(local_lib, winslash = "/", mustWork = FALSE), .libPaths())))
ensure_packages(c("colorspace", "DoE.base", "FrF2", "rsm"))

data_dir <- file.path(project_dir, "07_data_templates")
design_dir <- file.path(project_dir, "08_outputs", "design_matrices")
report_dir <- file.path(project_dir, "08_outputs", "reports")
dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(design_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)

set.seed(20260521)

# 1. 全因子设计：3 个二水平因素，适合少因素交互作用研究。
full_factorial <- expand.grid(
  A_temperature = c(-1, 1),
  B_time = c(-1, 1),
  C_pH = c(-1, 1)
)
full_factorial$standard_order <- seq_len(nrow(full_factorial))
full_factorial$run_order <- sample(seq_len(nrow(full_factorial)))
full_factorial$response <- NA_real_
full_factorial <- full_factorial[order(full_factorial$run_order), ]

write.csv(
  full_factorial,
  file.path(design_dir, "full_factorial_2level_3factor.csv"),
  row.names = FALSE
)

# 2. 部分因子设计：16-run、5 因素，适合筛选和别名结构演示。
fractional_design <- FrF2::FrF2(
  nruns = 16,
  nfactors = 5,
  factor.names = c("A_temperature", "B_time", "C_pH", "D_concentration", "E_speed"),
  randomize = TRUE
)
fractional_df <- as.data.frame(fractional_design)
fractional_df$run_order <- seq_len(nrow(fractional_df))
fractional_df$response <- NA_real_

write.csv(
  fractional_df,
  file.path(design_dir, "fractional_factorial_16run_5factor.csv"),
  row.names = FALSE
)

alias_notes <- capture.output({
  cat("部分因子设计别名结构参考：\n")
  print(summary(fractional_design))
  cat("\n说明：FrF2 的 summary 输出中包含 Design generating information 和 Alias structure。研发报告中应优先引用这些信息说明主效应和交互项是否混杂。\n")
})

# 3. Plackett-Burman 类型筛选设计：12-run、7 因素，适合早期粗筛。
pb_design <- FrF2::pb(
  nruns = 12,
  nfactors = 7,
  factor.names = paste0("F", 1:7),
  randomize = TRUE
)
pb_df <- as.data.frame(pb_design)
pb_df$run_order <- seq_len(nrow(pb_df))
pb_df$response <- NA_real_

write.csv(
  pb_df,
  file.path(design_dir, "plackett_burman_12run_7factor.csv"),
  row.names = FALSE
)

# 4. CCD 响应面设计：3 个连续因素，适合二次模型和优化。
ccd_design <- rsm::ccd(
  basis = ~ x1 + x2 + x3,
  n0 = c(4, 4),
  alpha = "rotatable",
  randomize = TRUE
)
ccd_df <- as.data.frame(ccd_design)
ccd_df$run_order <- seq_len(nrow(ccd_df))
ccd_df$response <- NA_real_

write.csv(
  ccd_df,
  file.path(design_dir, "ccd_3factor_response_surface.csv"),
  row.names = FALSE
)

notes <- c(
  "DOE 设计矩阵生成说明",
  paste0("生成时间：", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
  "",
  "1. full_factorial_2level_3factor.csv：用于少因素全因子研究，可估计主效应和交互作用。",
  "2. fractional_factorial_16run_5factor.csv：用于多因素筛选，需结合别名结构解释。",
  "3. plackett_burman_12run_7factor.csv：用于早期粗筛，不能直接作为优化设计。",
  "4. ccd_3factor_response_surface.csv：用于响应面二次模型、曲率判断和最优条件预测。",
  "",
  "部分因子设计别名结构输出如下：",
  alias_notes
)

writeLines(notes, file.path(report_dir, "design_matrix_generation_notes.txt"), useBytes = TRUE)
cat(paste(notes, collapse = "\n"))
cat("\n\n设计矩阵 CSV 已导出到：", design_dir, "\n")

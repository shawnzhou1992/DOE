# 04_rsm_analysis.R
# 输入数据格式：
#   文件：DOE_Research_Methods/07_data_templates/rsm_data_template.csv
#   必需列：
#     run_order
#     x1, x2, x3      连续因素的编码值，通常为 -1, 0, 1
#     response        连续响应变量
#   可选列：
#     temperature, time, pH 等真实实验条件，用于研发报告解释
#   命令行参数：
#     --data       输入 CSV 文件路径；默认使用 07_data_templates/rsm_data_template.csv
#     --response   响应变量列名；默认 response
#     --outdir     输出目录；默认沿用 08_outputs/tables、figures、reports
#     --prefix     输出文件名前缀；默认 rsm_demo
# 输出：
#   1) 二次响应面模型 ANOVA 表
#   2) lack-of-fit 检验表
#   3) R2 和调整 R2
#   4) 残差诊断图
#   5) 等高线图
#   6) 3D 响应面图
#   7) 网格搜索预测最优条件
#   8) 中文响应面分析结论模板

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
ensure_packages(c("ggplot2", "dplyr", "tidyr", "rsm", "gridExtra"))
source(file.path(script_dir, "functions", "io_utils.R"), encoding = "UTF-8")
source(file.path(script_dir, "functions", "model_utils.R"), encoding = "UTF-8")

tidy_anova <- function(fit) {
  tab <- as.data.frame(anova(fit))
  tab$term <- rownames(tab)
  rownames(tab) <- NULL
  tab <- tab[, c("term", setdiff(names(tab), "term"))]
  names(tab) <- make.names(names(tab))
  tab
}

tidy_lm <- function(fit, conf_int = TRUE) {
  co <- as.data.frame(summary(fit)$coefficients)
  co$term <- rownames(co)
  rownames(co) <- NULL
  names(co) <- c("estimate", "std.error", "statistic", "p.value", "term")
  co <- co[, c("term", "estimate", "std.error", "statistic", "p.value")]
  if (conf_int) {
    ci <- tryCatch(as.data.frame(confint(fit)), error = function(e) NULL)
    if (!is.null(ci)) {
      ci$term <- rownames(ci)
      rownames(ci) <- NULL
      names(ci)[1:2] <- c("conf.low", "conf.high")
      co <- merge(co, ci, by = "term", all.x = TRUE, sort = FALSE)
    }
  }
  co
}

cli <- doe_parse_cli_args(list(
  data = file.path(project_dir, "07_data_templates", "rsm_data_template.csv"),
  response = "response",
  outdir = "",
  prefix = "rsm_demo"
))

data_path <- doe_resolve_input_path(cli$data, project_dir)
response_col <- cli$response
prefix <- cli$prefix
user_outdir <- doe_resolve_output_dir(cli$outdir, project_dir)

if (!file.exists(data_path)) {
  stop("输入文件不存在：", data_path, call. = FALSE)
}

if (!is.null(user_outdir)) {
  table_dir <- user_outdir
  figure_dir <- user_outdir
  report_dir <- user_outdir
} else {
  table_dir <- file.path(project_dir, "08_outputs", "tables")
  figure_dir <- file.path(project_dir, "08_outputs", "figures")
  report_dir <- file.path(project_dir, "08_outputs", "reports")
}
dir.create(table_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)

dat <- doe_read_csv(data_path, check_names = FALSE)
required_cols <- c("x1", "x2", "x3", response_col)
if (!all(required_cols %in% names(dat))) {
  missing_cols <- setdiff(required_cols, names(dat))
  stop("响应面分析数据缺少必需列：", paste(missing_cols, collapse = ", "), "。", call. = FALSE)
}
if (!is.numeric(dat[[response_col]])) {
  stop("响应变量列必须为数值型：", response_col, call. = FALSE)
}
dat$response_value <- dat[[response_col]]

# 二次响应面模型：SO 表示一次项、二阶交互项和平方项。
fit_rsm <- rsm::rsm(response_value ~ SO(x1, x2, x3), data = dat)

# 同时保留 lm 形式，便于提取 R2、绘图和预测。
fit_lm <- lm(
  response_value ~ x1 + x2 + x3 +
    x1:x2 + x1:x3 + x2:x3 +
    I(x1^2) + I(x2^2) + I(x3^2),
  data = dat
)

anova_table <- doe_tidy_anova(fit_lm)
coef_table <- doe_tidy_lm(fit_lm, conf_int = TRUE)
model_summary <- summary(fit_lm)
r2_table <- doe_model_fit_metrics(fit_lm)

write.csv(anova_table, file.path(table_dir, paste0(prefix, "_anova.csv")), row.names = FALSE)
write.csv(coef_table, file.path(table_dir, paste0(prefix, "_coefficients.csv")), row.names = FALSE)
write.csv(r2_table, file.path(table_dir, paste0(prefix, "_model_fit_metrics.csv")), row.names = FALSE)

# 手动计算 lack-of-fit：需要重复点或中心点。
lof_table <- dat |>
  dplyr::group_by(x1, x2, x3) |>
  dplyr::mutate(group_mean = mean(response_value, na.rm = TRUE)) |>
  dplyr::ungroup()

pure_error_ss <- sum((lof_table$response_value - lof_table$group_mean)^2)
pure_error_df <- nrow(dat) - nrow(dplyr::distinct(dat, x1, x2, x3))
resid_ss <- sum(resid(fit_lm)^2)
resid_df <- df.residual(fit_lm)
lof_ss <- resid_ss - pure_error_ss
lof_df <- resid_df - pure_error_df

if (pure_error_df > 0 && lof_df > 0 && pure_error_ss > 0) {
  lof_ms <- lof_ss / lof_df
  pure_ms <- pure_error_ss / pure_error_df
  lof_f <- lof_ms / pure_ms
  lof_p <- 1 - pf(lof_f, lof_df, pure_error_df)
} else {
  lof_ms <- NA_real_
  pure_ms <- NA_real_
  lof_f <- NA_real_
  lof_p <- NA_real_
}

lack_of_fit_table <- data.frame(
  source = c("Lack_of_fit", "Pure_error"),
  df = c(lof_df, pure_error_df),
  ss = c(lof_ss, pure_error_ss),
  ms = c(lof_ms, pure_ms),
  F_value = c(lof_f, NA_real_),
  p_value = c(lof_p, NA_real_)
)
write.csv(lack_of_fit_table, file.path(table_dir, paste0(prefix, "_lack_of_fit_test.csv")), row.names = FALSE)

# 残差诊断图。
diag_data <- data.frame(
  fitted = fitted(fit_lm),
  residual = resid(fit_lm),
  std_residual = rstandard(fit_lm),
  run_order = dat$run_order
)

p_resid_fit <- ggplot2::ggplot(diag_data, ggplot2::aes(x = fitted, y = residual)) +
  ggplot2::geom_hline(yintercept = 0, linetype = 2, color = "#777777") +
  ggplot2::geom_point(size = 2.2, color = "#1B6A6F") +
  ggplot2::labs(x = "拟合值", y = "残差", title = "残差 vs 拟合值") +
  ggplot2::theme_minimal(base_size = 12)

p_qq <- ggplot2::ggplot(diag_data, ggplot2::aes(sample = std_residual)) +
  ggplot2::stat_qq(color = "#1B6A6F") +
  ggplot2::stat_qq_line(color = "#9A4F4F") +
  ggplot2::labs(x = "理论分位数", y = "标准化残差", title = "残差 Q-Q 图") +
  ggplot2::theme_minimal(base_size = 12)

p_run <- ggplot2::ggplot(diag_data, ggplot2::aes(x = run_order, y = residual)) +
  ggplot2::geom_hline(yintercept = 0, linetype = 2, color = "#777777") +
  ggplot2::geom_point(size = 2.2, color = "#1B6A6F") +
  ggplot2::geom_line(color = "#777777") +
  ggplot2::labs(x = "运行顺序", y = "残差", title = "残差 vs 运行顺序") +
  ggplot2::theme_minimal(base_size = 12)

png(file.path(figure_dir, paste0(prefix, "_residual_diagnostics.png")), width = 2400, height = 800, res = 300)
gridExtra::grid.arrange(p_resid_fit, p_qq, p_run, nrow = 1)
dev.off()

# 等高线图：固定 x3 = 0，展示 x1 与 x2 的响应面。
grid_2d <- expand.grid(
  x1 = seq(-1.2, 1.2, length.out = 80),
  x2 = seq(-1.2, 1.2, length.out = 80),
  x3 = 0
)
grid_2d$predicted <- predict(fit_lm, newdata = grid_2d)

p_contour <- ggplot2::ggplot(grid_2d, ggplot2::aes(x = x1, y = x2, z = predicted)) +
  ggplot2::geom_contour_filled(bins = 12) +
  ggplot2::geom_point(data = dat, ggplot2::aes(x = x1, y = x2), inherit.aes = FALSE, size = 1.8, color = "black") +
  ggplot2::labs(x = "x1 编码水平", y = "x2 编码水平", fill = "预测响应", title = "响应面等高线图（x3 = 0）") +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_contour_x1_x2.png")), p_contour, width = 7, height = 5.5, dpi = 300)

# 3D 响应面图：固定 x3 = 0。
x_seq <- seq(-1.2, 1.2, length.out = 50)
y_seq <- seq(-1.2, 1.2, length.out = 50)
surface_grid <- expand.grid(x1 = x_seq, x2 = y_seq, x3 = 0)
z_matrix <- matrix(predict(fit_lm, newdata = surface_grid), nrow = length(x_seq), ncol = length(y_seq))

png(file.path(figure_dir, paste0(prefix, "_3d_surface_x1_x2.png")), width = 1800, height = 1400, res = 250)
persp(
  x_seq, y_seq, z_matrix,
  theta = 35, phi = 25, expand = 0.65,
  col = "#9ED0C5",
  xlab = "x1", ylab = "x2", zlab = "Predicted response",
  main = "3D 响应面图（x3 = 0）"
)
dev.off()

# 网格搜索预测最优条件。默认目标为最大化用户指定的响应变量。
grid_3d <- expand.grid(
  x1 = seq(-1, 1, length.out = 61),
  x2 = seq(-1, 1, length.out = 61),
  x3 = seq(-1, 1, length.out = 61)
)
grid_3d$predicted <- predict(fit_lm, newdata = grid_3d)
best_condition <- grid_3d[which.max(grid_3d$predicted), ]
write.csv(best_condition, file.path(table_dir, paste0(prefix, "_predicted_best_condition.csv")), row.names = FALSE)

canonical_text <- capture.output({
  cat("rsm::canonical 输出：\n")
  print(rsm::canonical(fit_rsm))
})

interpretation <- c(
  "响应面分析结论模板",
  "================",
  paste0("模型 R2 = ", round(model_summary$r.squared, 4)),
  paste0("调整 R2 = ", round(model_summary$adj.r.squared, 4)),
  paste0("Lack-of-fit P 值 = ", ifelse(is.na(lof_p), "无法计算", round(lof_p, 4))),
  "",
  paste0("预测最优编码条件（默认最大化 ", response_col, "）："),
  paste(capture.output(print(best_condition)), collapse = "\n"),
  "",
  "研发解释模板：",
  "二次响应面模型用于判断关键连续因素的线性效应、交互作用和曲率。若 lack-of-fit 不显著且残差诊断可接受，可使用模型在设计空间内预测推荐条件。若最优条件靠近边界或预测区间较宽，应增加确认实验或扩展设计空间。",
  "",
  canonical_text
)

writeLines(interpretation, file.path(report_dir, paste0(prefix, "_interpretation.txt")), useBytes = TRUE)
cat(paste(interpretation, collapse = "\n"))
cat("\n\n响应面分析完成。\n")

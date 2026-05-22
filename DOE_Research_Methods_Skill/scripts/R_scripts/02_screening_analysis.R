# 02_screening_analysis.R
# 输入数据格式：
#   文件：DOE_Research_Methods/07_data_templates/screening_data_template.csv
#   必需列：
#     run_order     实验运行顺序
#     batch         批次或区组，可为 B1/B2 等
#     response      连续响应变量
#     其他以 A_、B_、C_ 等命名的数值列为二水平编码因素，推荐取值 -1/+1
#   命令行参数：
#     --data       输入 CSV 文件路径；默认使用 07_data_templates/screening_data_template.csv
#     --response   响应变量列名；默认 response
#     --outdir     输出目录；默认沿用 08_outputs/tables、figures、reports
#     --prefix     输出文件名前缀；默认 screening_demo
# 输出：
#   1) ANOVA 表 CSV
#   2) 因素效应排序 CSV
#   3) 主效应图 PNG
#   4) Pareto 图 PNG
#   5) 半正态图 PNG
#   6) 中文显著因素解释模板 TXT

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
ensure_packages(c("ggplot2", "dplyr", "tidyr"))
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
  data = file.path(project_dir, "07_data_templates", "screening_data_template.csv"),
  response = "response",
  outdir = "",
  prefix = "screening_demo"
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

if (!response_col %in% names(dat)) {
  stop("响应变量列不存在：", response_col, "。请用 --response 指定 CSV 中已有的响应列。", call. = FALSE)
}
if (!is.numeric(dat[[response_col]])) {
  stop("响应变量列必须为数值型：", response_col, call. = FALSE)
}
if (!"batch" %in% names(dat)) {
  stop("筛选设计数据缺少必需列：batch。", call. = FALSE)
}

response_like_cols <- grep("^response", names(dat), value = TRUE)
meta_cols <- unique(c("run_order", "standard_order", "batch", "replicate", response_col, response_like_cols))
factor_cols <- setdiff(names(dat), meta_cols)
factor_cols <- factor_cols[vapply(dat[factor_cols], is.numeric, logical(1))]

if (length(factor_cols) == 0) stop("未识别到数值型 DOE 因素列。请确认除元数据和响应列外至少有一个数值型因素列。", call. = FALSE)

# 筛选设计通常先拟合主效应线性模型。若设计分辨率和自由度允许，再考虑交互项。
model_formula <- as.formula(
  paste(response_col, "~", paste(c(factor_cols, "batch"), collapse = " + "))
)

fit <- lm(model_formula, data = dat)

anova_table <- doe_tidy_anova(fit)
coef_table <- doe_tidy_lm(fit, conf_int = TRUE)

effect_table <- coef_table |>
  dplyr::filter(term %in% factor_cols) |>
  dplyr::mutate(
    abs_estimate = abs(estimate),
    direction = dplyr::case_when(
      estimate > 0 ~ "正向：高水平提高响应",
      estimate < 0 ~ "负向：高水平降低响应",
      TRUE ~ "接近 0"
    )
  ) |>
  dplyr::arrange(dplyr::desc(abs_estimate))

write.csv(anova_table, file.path(table_dir, paste0(prefix, "_anova.csv")), row.names = FALSE)
write.csv(effect_table, file.path(table_dir, paste0(prefix, "_effects.csv")), row.names = FALSE)

# 主效应图：展示各因素不同水平下的平均响应。
main_effect_data <- dat |>
  tidyr::pivot_longer(cols = dplyr::all_of(factor_cols), names_to = "factor", values_to = "level") |>
  dplyr::group_by(factor, level) |>
  dplyr::summarise(
    mean_response = mean(.data[[response_col]], na.rm = TRUE),
    se_response = sd(.data[[response_col]], na.rm = TRUE) / sqrt(dplyr::n()),
    .groups = "drop"
  )

p_main <- ggplot2::ggplot(main_effect_data, ggplot2::aes(x = factor(level), y = mean_response, group = factor)) +
  ggplot2::geom_point(size = 2.4, color = "#1B6A6F") +
  ggplot2::geom_line(color = "#1B6A6F", linewidth = 0.7) +
  ggplot2::geom_errorbar(
    ggplot2::aes(ymin = mean_response - se_response, ymax = mean_response + se_response),
    width = 0.12,
    color = "#555555"
  ) +
  ggplot2::facet_wrap(~ factor, scales = "free_x") +
  ggplot2::labs(x = "编码水平", y = "平均响应", title = "筛选设计主效应图") +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_main_effect_plot.png")), p_main, width = 8, height = 5, dpi = 300)

# Pareto 图：按回归系数绝对值排序，适合筛选关键因素。
p_pareto <- ggplot2::ggplot(effect_table, ggplot2::aes(x = reorder(term, abs_estimate), y = abs_estimate, fill = estimate > 0)) +
  ggplot2::geom_col(width = 0.7) +
  ggplot2::coord_flip() +
  ggplot2::scale_fill_manual(values = c("#9A4F4F", "#1B6A6F"), labels = c("负向", "正向"), name = "方向") +
  ggplot2::labs(x = "因素", y = "回归系数绝对值", title = "筛选因素 Pareto 图") +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_pareto_plot.png")), p_pareto, width = 7, height = 5, dpi = 300)

# 半正态图：辅助识别少数较大效应。
half_normal_data <- effect_table |>
  dplyr::arrange(abs_estimate) |>
  dplyr::mutate(
    rank = dplyr::row_number(),
    half_normal_quantile = qnorm((rank - 0.5 + n()) / (2 * n()))
  )

p_half <- ggplot2::ggplot(half_normal_data, ggplot2::aes(x = half_normal_quantile, y = abs_estimate, label = term)) +
  ggplot2::geom_point(size = 2.4, color = "#1B6A6F") +
  ggplot2::geom_text(vjust = -0.7, size = 3.2) +
  ggplot2::labs(x = "半正态理论分位数", y = "回归系数绝对值", title = "筛选因素半正态图") +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_half_normal_plot.png")), p_half, width = 7, height = 5, dpi = 300)

top_effects <- head(effect_table, 3)
interpretation <- c(
  "筛选设计解释提示",
  "================",
  paste0("输入数据：", data_path),
  paste0("模型公式：", deparse(model_formula)),
  "",
  "效应排序前 3 位：",
  paste0(
    seq_len(nrow(top_effects)), ". ",
    top_effects$term,
    "；估计系数 = ", round(top_effects$estimate, 3),
    "；方向 = ", top_effects$direction
  ),
  "",
  "研发解释模板：",
  paste0("本轮筛选设计的目标是识别影响 ", response_col, " 的候选关键因素。线性模型显示，效应较大的因素应优先进入下一轮确认或优化实验。若当前设计为部分因子或 PB 设计，应结合别名结构解释，不应直接把显著因素作为最终工艺结论。"),
  "",
  "报告建议：",
  "1. 报告因素效应大小和方向，而不是只报告 P 值。",
  "2. 对效应较大的因素，结合研发机理判断是否保留。",
  "3. 对可能混杂的因素，建议追加确认实验或折叠设计。"
)

writeLines(interpretation, file.path(report_dir, paste0(prefix, "_interpretation.txt")), useBytes = TRUE)
cat(paste(interpretation, collapse = "\n"))
cat("\n\n筛选设计分析完成。\n")

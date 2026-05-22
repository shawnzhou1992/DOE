# 05_robustness_analysis.R
# 输入数据格式：
#   文件：DOE_Research_Methods/07_data_templates/robustness_data_template.csv
#   必需列：
#     run_order
#     temperature_shift    关键因素小范围波动，编码值 -1/0/1
#     pH_shift             关键因素小范围波动，编码值 -1/0/1
#     noise_condition      噪声条件，例如 batch_low、batch_high、humidity_high
#     replicate            重复编号
#     response             连续响应变量
#   命令行参数：
#     --data       输入 CSV 文件路径；默认使用 07_data_templates/robustness_data_template.csv
#     --response   响应变量列名；默认 response
#     --outdir     输出目录；默认沿用 08_outputs/tables、figures、reports
#     --prefix     输出文件名前缀；默认 robustness_demo
# 输出：
#   1) 各条件均值、标准差、CV 表
#   2) 回归/ANOVA 模型结果
#   3) 均值-CV 稳健性图
#   4) 噪声条件箱线图
#   5) 稳健性判断和中文结论模板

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
  data = file.path(project_dir, "07_data_templates", "robustness_data_template.csv"),
  response = "response",
  outdir = "",
  prefix = "robustness_demo"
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
required_cols <- c("temperature_shift", "pH_shift", "noise_condition", "replicate", response_col)
if (!all(required_cols %in% names(dat))) {
  missing_cols <- setdiff(required_cols, names(dat))
  stop("稳健性分析数据缺少必需列：", paste(missing_cols, collapse = ", "), "。", call. = FALSE)
}
if (!is.numeric(dat[[response_col]])) {
  stop("响应变量列必须为数值型：", response_col, call. = FALSE)
}
dat$response_value <- dat[[response_col]]

dat <- dat |>
  dplyr::mutate(noise_condition = factor(noise_condition))

# 稳健性阈值：可按具体项目修改。
spec_lower <- 85
cv_limit <- 0.03

condition_summary <- dat |>
  dplyr::group_by(temperature_shift, pH_shift) |>
  dplyr::summarise(
    n = dplyr::n(),
    mean_response = mean(response_value, na.rm = TRUE),
    sd_response = sd(response_value, na.rm = TRUE),
    cv_response = sd_response / mean_response,
    min_response = min(response_value, na.rm = TRUE),
    max_response = max(response_value, na.rm = TRUE),
    robust_flag = mean_response >= spec_lower & cv_response <= cv_limit,
    .groups = "drop"
  ) |>
  dplyr::arrange(dplyr::desc(robust_flag), cv_response, dplyr::desc(mean_response))

noise_summary <- dat |>
  dplyr::group_by(noise_condition) |>
  dplyr::summarise(
    n = dplyr::n(),
    mean_response = mean(response_value),
    sd_response = sd(response_value),
    cv_response = sd_response / mean_response,
    .groups = "drop"
  )

write.csv(condition_summary, file.path(table_dir, paste0(prefix, "_condition_summary.csv")), row.names = FALSE)
write.csv(noise_summary, file.path(table_dir, paste0(prefix, "_noise_summary.csv")), row.names = FALSE)

# 均值模型：判断小范围因素波动、噪声条件和交互作用是否影响响应均值。
fit_mean <- lm(response_value ~ temperature_shift * pH_shift + noise_condition, data = dat)
mean_anova <- doe_tidy_anova(fit_mean)
mean_coef <- doe_tidy_lm(fit_mean, conf_int = TRUE)
write.csv(mean_anova, file.path(table_dir, paste0(prefix, "_mean_model_anova.csv")), row.names = FALSE)
write.csv(mean_coef, file.path(table_dir, paste0(prefix, "_mean_model_coefficients.csv")), row.names = FALSE)

# 波动模型：用每个条件的标准差或 CV 评估稳健性。
fit_cv <- lm(cv_response ~ temperature_shift + pH_shift + temperature_shift:pH_shift, data = condition_summary)
cv_coef <- doe_tidy_lm(fit_cv, conf_int = TRUE)
write.csv(cv_coef, file.path(table_dir, paste0(prefix, "_cv_model_coefficients.csv")), row.names = FALSE)

p_mean_cv <- ggplot2::ggplot(
  condition_summary,
  ggplot2::aes(x = mean_response, y = cv_response, color = robust_flag)
) +
  ggplot2::geom_vline(xintercept = spec_lower, linetype = 2, color = "#777777") +
  ggplot2::geom_hline(yintercept = cv_limit, linetype = 2, color = "#777777") +
  ggplot2::geom_point(size = 3) +
  ggplot2::geom_text(
    ggplot2::aes(label = paste0("T", temperature_shift, "_pH", pH_shift)),
    vjust = -0.8,
    size = 3
  ) +
  ggplot2::scale_color_manual(values = c("#9A4F4F", "#1B6A6F"), labels = c("需谨慎", "稳健候选"), name = "判断") +
  ggplot2::labs(
    x = "平均响应",
    y = "CV",
    title = "稳健性判断图：均值与波动"
  ) +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_mean_cv_plot.png")), p_mean_cv, width = 7.5, height = 5.5, dpi = 300)

p_noise <- ggplot2::ggplot(dat, ggplot2::aes(x = noise_condition, y = response_value, fill = noise_condition)) +
  ggplot2::geom_boxplot(alpha = 0.75, outlier.color = "#9A4F4F") +
  ggplot2::geom_jitter(width = 0.08, alpha = 0.55, size = 1.5) +
  ggplot2::labs(x = "噪声条件", y = "响应", title = "不同噪声条件下的响应分布") +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(legend.position = "none")

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_noise_boxplot.png")), p_noise, width = 7.5, height = 5.5, dpi = 300)

best_condition <- condition_summary |>
  dplyr::filter(robust_flag) |>
  dplyr::slice_head(n = 1)

if (nrow(best_condition) == 0) {
  best_text <- "当前阈值下未发现同时满足均值和 CV 要求的稳健条件。"
} else {
  best_text <- paste0(
    "推荐稳健候选条件：temperature_shift = ", best_condition$temperature_shift,
    ", pH_shift = ", best_condition$pH_shift,
    "；平均响应 = ", round(best_condition$mean_response, 2),
    "；CV = ", round(best_condition$cv_response, 4)
  )
}

interpretation <- c(
  "稳健性分析结论模板",
  "================",
  paste0("规格下限 spec_lower = ", spec_lower),
  paste0("CV 阈值 cv_limit = ", cv_limit),
  best_text,
  "",
  "研发解释模板：",
  "稳健性研究不能只看平均响应，还要看小范围因素波动和噪声条件下的响应波动。若某条件平均响应较高但 CV 较大，说明该条件可能对噪声敏感。稳健候选条件应同时满足响应水平和波动要求，并通过确认实验覆盖批次、设备或环境差异。",
  "",
  "报告建议：",
  "1. 报告每个条件的均值、标准差和 CV。",
  "2. 说明噪声因素是否造成系统性响应变化。",
  "3. 若不存在稳健候选条件，应建议缩小工艺波动或重新优化控制因素。"
)

writeLines(interpretation, file.path(report_dir, paste0(prefix, "_interpretation.txt")), useBytes = TRUE)
cat(paste(interpretation, collapse = "\n"))
cat("\n\n稳健性分析完成。\n")

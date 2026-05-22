# 03_factorial_analysis.R
# 输入数据格式：
#   默认读取 DOE_Research_Methods/07_data_templates/screening_data_template.csv
#   必需列：
#     run_order, batch, response
#     多个二水平编码因素列，例如 A_temperature、B_time、C_pH 等，推荐取值 -1/+1
#   命令行参数：
#     --data       输入 CSV 文件路径；默认使用 07_data_templates/screening_data_template.csv
#     --response   响应变量列名；默认 response
#     --outdir     输出目录；默认沿用 08_outputs/tables、figures、reports
#     --prefix     输出文件名前缀；默认 factorial_demo
# 输出：
#   1) 主效应模型和交互模型 ANOVA 表
#   2) 模型系数表
#   3) 交互作用图
#   4) 可用时输出别名结构提示
#   5) 中文研发结论模板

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
ensure_packages(c("ggplot2", "dplyr", "tidyr", "colorspace", "DoE.base", "FrF2", "car"))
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
  prefix = "factorial_demo"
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
  stop("因子设计数据缺少必需列：batch。", call. = FALSE)
}

response_like_cols <- grep("^response", names(dat), value = TRUE)
meta_cols <- unique(c("run_order", "standard_order", "batch", "replicate", response_col, response_like_cols))
factor_cols <- setdiff(names(dat), meta_cols)
factor_cols <- factor_cols[vapply(dat[factor_cols], is.numeric, logical(1))]
if (length(factor_cols) < 2) stop("全因子/部分因子分析至少需要两个数值型因素列。请检查输入数据。", call. = FALSE)

# 主效应模型：用于估计每个因素平均影响。
main_formula <- as.formula(
  paste(response_col, "~", paste(c(factor_cols, "batch"), collapse = " + "))
)
fit_main <- lm(main_formula, data = dat)

# 交互模型：为避免过度拟合，默认只对前三个因素估计二阶交互，其余因素保留主效应。
interaction_base <- factor_cols[seq_len(min(3, length(factor_cols)))]
remaining_factors <- setdiff(factor_cols, interaction_base)
interaction_terms <- paste0("(", paste(interaction_base, collapse = " + "), ")^2")
rhs <- paste(c(interaction_terms, remaining_factors, "batch"), collapse = " + ")
interaction_formula <- as.formula(paste(response_col, "~", rhs))
fit_interaction <- lm(interaction_formula, data = dat)

main_anova <- doe_tidy_anova(fit_main)
interaction_anova <- doe_tidy_anova(fit_interaction)
coef_interaction <- doe_tidy_lm(fit_interaction, conf_int = TRUE)

write.csv(main_anova, file.path(table_dir, paste0(prefix, "_main_effect_anova.csv")), row.names = FALSE)
write.csv(interaction_anova, file.path(table_dir, paste0(prefix, "_interaction_anova.csv")), row.names = FALSE)
write.csv(coef_interaction, file.path(table_dir, paste0(prefix, "_interaction_coefficients.csv")), row.names = FALSE)

if (requireNamespace("car", quietly = TRUE)) {
  car_anova <- tryCatch(
    as.data.frame(car::Anova(fit_interaction, type = 2)),
    error = function(e) {
      cat("Type II ANOVA 未能计算：", conditionMessage(e), "。将继续输出常规 ANOVA 和模型系数。\n", sep = "")
      NULL
    }
  )
  if (!is.null(car_anova)) {
    car_anova$term <- rownames(car_anova)
    write.csv(car_anova, file.path(table_dir, paste0(prefix, "_type2_anova.csv")), row.names = FALSE)
  }
}

# 绘制前两个因素的交互作用图。
plot_factor_a <- factor_cols[1]
plot_factor_b <- factor_cols[2]
interaction_data <- dat |>
  dplyr::group_by(.data[[plot_factor_a]], .data[[plot_factor_b]]) |>
  dplyr::summarise(mean_response = mean(.data[[response_col]], na.rm = TRUE), .groups = "drop")

p_interaction <- ggplot2::ggplot(
  interaction_data,
  ggplot2::aes(
    x = factor(.data[[plot_factor_a]]),
    y = mean_response,
    color = factor(.data[[plot_factor_b]]),
    group = factor(.data[[plot_factor_b]])
  )
) +
  ggplot2::geom_point(size = 2.5) +
  ggplot2::geom_line(linewidth = 0.8) +
  ggplot2::labs(
    x = plot_factor_a,
    y = "平均响应",
    color = plot_factor_b,
    title = paste("交互作用图：", plot_factor_a, "×", plot_factor_b)
  ) +
  ggplot2::theme_minimal(base_size = 12)

ggplot2::ggsave(file.path(figure_dir, paste0(prefix, "_interaction_plot.png")), p_interaction, width = 7, height = 5, dpi = 300)

# 如果数据是二水平且运行数允许，输出一个参考别名结构。
alias_text <- tryCatch({
  if (all(vapply(dat[factor_cols], function(x) all(na.omit(unique(x)) %in% c(-1, 1)), logical(1)))) {
    reference_design <- FrF2::FrF2(
      nruns = nrow(dat),
      nfactors = length(factor_cols),
      factor.names = factor_cols,
      randomize = FALSE
    )
    capture.output({
      cat("参考别名结构：\n")
      print(summary(reference_design))
      cat("\n说明：FrF2 的 summary 输出中包含生成信息和 Alias structure，可用于判断主效应与二阶交互项是否混杂。\n")
    })
  } else {
    "当前数据不是标准 -1/+1 二水平编码，未生成别名结构。"
  }
}, error = function(e) {
  paste("无法自动生成别名结构：", conditionMessage(e))
})

writeLines(alias_text, file.path(report_dir, paste0(prefix, "_alias_structure_notes.txt")), useBytes = TRUE)

top_terms <- coef_interaction |>
  dplyr::filter(term != "(Intercept)") |>
  dplyr::mutate(abs_estimate = abs(estimate)) |>
  dplyr::arrange(dplyr::desc(abs_estimate)) |>
  dplyr::slice_head(n = 5)

interpretation <- c(
  "全因子/部分因子分析结论模板",
  "========================",
  paste0("主效应模型：", deparse(main_formula)),
  paste0("交互模型：", deparse(interaction_formula)),
  "",
  "效应较大的模型项：",
  paste0(top_terms$term, "；估计系数 = ", round(top_terms$estimate, 3), collapse = "\n"),
  "",
  "研发解释模板：",
  "交互作用模型用于判断因素是否可以独立优化。若交互项效应较大或显著，报告中应按因素组合解释，而不能只写单因素高低水平建议。若当前设计为部分因子设计，必须结合别名结构说明哪些效应可能混杂。",
  "",
  "建议表述：",
  paste0("本轮 DOE 显示关键因素及其交互项对 ", response_col, " 存在影响。若交互作用图线条不平行或交互项系数较大，建议在下一轮设计中同时保留相关因素，并围绕组合条件开展响应面或确认实验。")
)

writeLines(interpretation, file.path(report_dir, paste0(prefix, "_interpretation.txt")), useBytes = TRUE)
cat(paste(interpretation, collapse = "\n"))
cat("\n\n全因子/部分因子分析完成。\n")

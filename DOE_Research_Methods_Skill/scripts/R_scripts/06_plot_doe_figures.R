# 06_plot_doe_figures.R
# 输入数据格式：
#   本脚本封装 DOE 常用绘图函数。独立运行时会读取：
#     1) 07_data_templates/screening_data_template.csv
#     2) 07_data_templates/rsm_data_template.csv
#   并生成示例图形。
# 函数包括：
#   plot_main_effects      主效应图
#   plot_interaction_pair  交互作用图
#   plot_pareto_effects    Pareto 图
#   plot_residuals         残差诊断图
#   plot_rsm_contour       等高线图
#   plot_rsm_surface       3D 响应面图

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

# 主效应图：适合筛选设计和全因子设计报告。
plot_main_effects <- function(data, response, factors, title = "DOE 主效应图") {
  main_data <- data |>
    tidyr::pivot_longer(cols = dplyr::all_of(factors), names_to = "factor", values_to = "level") |>
    dplyr::group_by(factor, level) |>
    dplyr::summarise(
      mean_response = mean(.data[[response]], na.rm = TRUE),
      se_response = sd(.data[[response]], na.rm = TRUE) / sqrt(dplyr::n()),
      .groups = "drop"
    )

  ggplot2::ggplot(main_data, ggplot2::aes(x = factor(level), y = mean_response, group = factor)) +
    ggplot2::geom_point(size = 2.4, color = "#1B6A6F") +
    ggplot2::geom_line(color = "#1B6A6F", linewidth = 0.7) +
    ggplot2::geom_errorbar(
      ggplot2::aes(ymin = mean_response - se_response, ymax = mean_response + se_response),
      width = 0.12,
      color = "#555555"
    ) +
    ggplot2::facet_wrap(~ factor, scales = "free_x") +
    ggplot2::labs(x = "因素水平", y = paste("平均", response), title = title) +
    ggplot2::theme_minimal(base_size = 12)
}

# 交互作用图：线条不平行或交叉时提示存在交互作用。
plot_interaction_pair <- function(data, response, factor_a, factor_b, title = NULL) {
  if (is.null(title)) title <- paste("交互作用图：", factor_a, "×", factor_b)

  interaction_data <- data |>
    dplyr::group_by(.data[[factor_a]], .data[[factor_b]]) |>
    dplyr::summarise(mean_response = mean(.data[[response]], na.rm = TRUE), .groups = "drop")

  ggplot2::ggplot(
    interaction_data,
    ggplot2::aes(
      x = factor(.data[[factor_a]]),
      y = mean_response,
      color = factor(.data[[factor_b]]),
      group = factor(.data[[factor_b]])
    )
  ) +
    ggplot2::geom_point(size = 2.5) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::labs(x = factor_a, y = paste("平均", response), color = factor_b, title = title) +
    ggplot2::theme_minimal(base_size = 12)
}

# Pareto 图：展示模型项效应绝对值排序。
plot_pareto_effects <- function(model, title = "DOE 效应 Pareto 图") {
  co <- as.data.frame(summary(model)$coefficients)
  co$term <- rownames(co)
  rownames(co) <- NULL
  names(co) <- c("estimate", "std.error", "statistic", "p.value", "term")
  effect_data <- co |>
    dplyr::filter(term != "(Intercept)") |>
    dplyr::mutate(abs_estimate = abs(estimate)) |>
    dplyr::arrange(dplyr::desc(abs_estimate))

  ggplot2::ggplot(effect_data, ggplot2::aes(x = reorder(term, abs_estimate), y = abs_estimate, fill = estimate > 0)) +
    ggplot2::geom_col(width = 0.7) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c("#9A4F4F", "#1B6A6F"), labels = c("负向", "正向"), name = "方向") +
    ggplot2::labs(x = "模型项", y = "回归系数绝对值", title = title) +
    ggplot2::theme_minimal(base_size = 12)
}

# 残差诊断图：报告中至少应包含残差 vs 拟合值和 Q-Q 图。
plot_residuals <- function(model, run_order = NULL, title_prefix = "残差诊断") {
  diag_data <- data.frame(
    fitted = fitted(model),
    residual = resid(model),
    std_residual = rstandard(model),
    run_order = if (is.null(run_order)) seq_along(resid(model)) else run_order
  )

  p1 <- ggplot2::ggplot(diag_data, ggplot2::aes(x = fitted, y = residual)) +
    ggplot2::geom_hline(yintercept = 0, linetype = 2, color = "#777777") +
    ggplot2::geom_point(size = 2.2, color = "#1B6A6F") +
    ggplot2::labs(x = "拟合值", y = "残差", title = paste(title_prefix, "- 残差 vs 拟合值")) +
    ggplot2::theme_minimal(base_size = 12)

  p2 <- ggplot2::ggplot(diag_data, ggplot2::aes(sample = std_residual)) +
    ggplot2::stat_qq(color = "#1B6A6F") +
    ggplot2::stat_qq_line(color = "#9A4F4F") +
    ggplot2::labs(x = "理论分位数", y = "标准化残差", title = paste(title_prefix, "- Q-Q 图")) +
    ggplot2::theme_minimal(base_size = 12)

  list(residual_vs_fitted = p1, qq_plot = p2)
}

# 等高线图：用于响应面模型，默认固定第三个因素为 0。
plot_rsm_contour <- function(model, x_var = "x1", y_var = "x2", fixed = list(x3 = 0), title = "响应面等高线图") {
  x_seq <- seq(-1.2, 1.2, length.out = 80)
  y_seq <- seq(-1.2, 1.2, length.out = 80)
  grid <- expand.grid(x_seq, y_seq)
  names(grid) <- c(x_var, y_var)

  for (nm in names(fixed)) grid[[nm]] <- fixed[[nm]]
  grid$predicted <- predict(model, newdata = grid)

  ggplot2::ggplot(grid, ggplot2::aes(x = .data[[x_var]], y = .data[[y_var]], z = predicted)) +
    ggplot2::geom_contour_filled(bins = 12) +
    ggplot2::labs(x = x_var, y = y_var, fill = "预测响应", title = title) +
    ggplot2::theme_minimal(base_size = 12)
}

# 3D 响应面图：使用 base::persp 输出适合研发报告的 PNG。
plot_rsm_surface <- function(model, output_file, x_var = "x1", y_var = "x2", fixed = list(x3 = 0), title = "3D 响应面图") {
  x_seq <- seq(-1.2, 1.2, length.out = 50)
  y_seq <- seq(-1.2, 1.2, length.out = 50)
  grid <- expand.grid(x_seq, y_seq)
  names(grid) <- c(x_var, y_var)
  for (nm in names(fixed)) grid[[nm]] <- fixed[[nm]]

  z_matrix <- matrix(predict(model, newdata = grid), nrow = length(x_seq), ncol = length(y_seq))

  png(output_file, width = 1800, height = 1400, res = 250)
  persp(
    x_seq, y_seq, z_matrix,
    theta = 35, phi = 25, expand = 0.65,
    col = "#9ED0C5",
    xlab = x_var, ylab = y_var, zlab = "Predicted response",
    main = title
  )
  dev.off()
  invisible(output_file)
}

# 独立运行示例：读取模板数据并生成一组报告图形。
script_dir <- doe_get_script_dir()
project_dir <- normalizePath(file.path(script_dir, ".."), winslash = "/", mustWork = FALSE)
local_lib <- file.path(project_dir, "09_R_library")
dir.create(local_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(unique(c(normalizePath(local_lib, winslash = "/", mustWork = FALSE), .libPaths())))
ensure_packages(c("ggplot2", "dplyr", "tidyr"))
source(file.path(script_dir, "functions", "plot_utils.R"), encoding = "UTF-8")

# 保留旧函数名，内部委托到 functions/plot_utils.R，便于既有脚本继续 source 使用。
plot_main_effects <- doe_plot_main_effects
plot_interaction_pair <- doe_plot_interaction_pair
plot_residuals <- function(model, run_order = NULL, title_prefix = "残差诊断") {
  plots <- doe_plot_residual_diagnostics(model, run_order = run_order, title_prefix = title_prefix)
  list(residual_vs_fitted = plots$residual_vs_fitted, qq_plot = plots$qq_plot)
}
plot_rsm_contour <- doe_plot_rsm_contour
plot_rsm_surface <- doe_save_rsm_surface
plot_pareto_effects <- function(model, title = "DOE 效应 Pareto 图") {
  co <- as.data.frame(summary(model)$coefficients)
  co$term <- rownames(co)
  rownames(co) <- NULL
  names(co) <- c("estimate", "std.error", "statistic", "p.value", "term")
  effect_data <- co |>
    dplyr::filter(term != "(Intercept)") |>
    dplyr::mutate(abs_estimate = abs(estimate)) |>
    dplyr::arrange(dplyr::desc(abs_estimate))
  doe_plot_pareto_effects(effect_data, title = title)
}

data_dir <- file.path(project_dir, "07_data_templates")
figure_dir <- file.path(project_dir, "08_outputs", "figures")
report_dir <- file.path(project_dir, "08_outputs", "reports")
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)

screening_path <- file.path(data_dir, "screening_data_template.csv")
rsm_path <- file.path(data_dir, "rsm_data_template.csv")

if (file.exists(screening_path)) {
  screening <- read.csv(screening_path, check.names = FALSE)
  factors <- setdiff(names(screening), c("run_order", "standard_order", "batch", "replicate", "response"))
  factors <- factors[vapply(screening[factors], is.numeric, logical(1))]
  fit_screen <- lm(as.formula(paste("response ~", paste(factors, collapse = " + "))), data = screening)

  ggplot2::ggsave(
    file.path(figure_dir, "common_main_effects_example.png"),
    plot_main_effects(screening, "response", factors),
    width = 8, height = 5, dpi = 300
  )
  ggplot2::ggsave(
    file.path(figure_dir, "common_interaction_example.png"),
    plot_interaction_pair(screening, "response", factors[1], factors[2]),
    width = 7, height = 5, dpi = 300
  )
  ggplot2::ggsave(
    file.path(figure_dir, "common_pareto_example.png"),
    plot_pareto_effects(fit_screen),
    width = 7, height = 5, dpi = 300
  )
}

if (file.exists(rsm_path)) {
  rsm_dat <- read.csv(rsm_path, check.names = FALSE)
  fit_rsm <- lm(
    response ~ x1 + x2 + x3 + x1:x2 + x1:x3 + x2:x3 + I(x1^2) + I(x2^2) + I(x3^2),
    data = rsm_dat
  )
  resid_plots <- plot_residuals(fit_rsm, run_order = rsm_dat$run_order)
  ggplot2::ggsave(file.path(figure_dir, "common_residual_vs_fitted_example.png"), resid_plots$residual_vs_fitted, width = 6, height = 4.5, dpi = 300)
  ggplot2::ggsave(file.path(figure_dir, "common_residual_qq_example.png"), resid_plots$qq_plot, width = 6, height = 4.5, dpi = 300)
  ggplot2::ggsave(file.path(figure_dir, "common_rsm_contour_example.png"), plot_rsm_contour(fit_rsm), width = 7, height = 5.5, dpi = 300)
  plot_rsm_surface(fit_rsm, file.path(figure_dir, "common_rsm_surface_example.png"))
}

writeLines(
  c(
    "DOE 绘图函数脚本已运行。",
    "这些函数可在其他分析脚本中 source 后复用，也可直接运行本脚本生成示例图。",
    "图形输出目录：",
    figure_dir
  ),
  file.path(report_dir, "plot_function_notes.txt"),
  useBytes = TRUE
)

cat("DOE 常用绘图函数已加载并生成示例图。\n")

# plot_utils.R
# DOE 项目通用绘图函数。调用前请确保 ggplot2/dplyr/tidyr/gridExtra 已安装。

doe_plot_main_effects <- function(data, response, factors, title = "DOE 主效应图") {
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

doe_plot_interaction_pair <- function(data, response, factor_a, factor_b, title = NULL) {
  if (is.null(title)) title <- paste("交互作用图：", factor_a, "x", factor_b)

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

doe_plot_pareto_effects <- function(effect_table, title = "DOE 效应 Pareto 图") {
  effect_data <- effect_table
  if (!"abs_estimate" %in% names(effect_data)) effect_data$abs_estimate <- abs(effect_data$estimate)

  ggplot2::ggplot(effect_data, ggplot2::aes(x = reorder(term, abs_estimate), y = abs_estimate, fill = estimate > 0)) +
    ggplot2::geom_col(width = 0.7) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c("#9A4F4F", "#1B6A6F"), labels = c("负向", "正向"), name = "方向") +
    ggplot2::labs(x = "模型项", y = "回归系数绝对值", title = title) +
    ggplot2::theme_minimal(base_size = 12)
}

doe_plot_residual_diagnostics <- function(model, run_order = NULL, title_prefix = "残差诊断") {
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

  p3 <- ggplot2::ggplot(diag_data, ggplot2::aes(x = run_order, y = residual)) +
    ggplot2::geom_hline(yintercept = 0, linetype = 2, color = "#777777") +
    ggplot2::geom_point(size = 2.2, color = "#1B6A6F") +
    ggplot2::geom_line(color = "#777777") +
    ggplot2::labs(x = "运行顺序", y = "残差", title = paste(title_prefix, "- 残差 vs 运行顺序")) +
    ggplot2::theme_minimal(base_size = 12)

  list(residual_vs_fitted = p1, qq_plot = p2, residual_vs_run = p3)
}

doe_save_residual_diagnostics <- function(model, output_file, run_order = NULL) {
  plots <- doe_plot_residual_diagnostics(model, run_order = run_order)
  png(output_file, width = 2400, height = 800, res = 300)
  gridExtra::grid.arrange(plots$residual_vs_fitted, plots$qq_plot, plots$residual_vs_run, nrow = 1)
  dev.off()
  invisible(output_file)
}

doe_plot_rsm_contour <- function(model, x_var = "x1", y_var = "x2", fixed = list(x3 = 0), observed = NULL, title = "响应面等高线图") {
  x_seq <- seq(-1.2, 1.2, length.out = 80)
  y_seq <- seq(-1.2, 1.2, length.out = 80)
  grid <- expand.grid(x_seq, y_seq)
  names(grid) <- c(x_var, y_var)
  for (nm in names(fixed)) grid[[nm]] <- fixed[[nm]]
  grid$predicted <- predict(model, newdata = grid)

  p <- ggplot2::ggplot(grid, ggplot2::aes(x = .data[[x_var]], y = .data[[y_var]], z = predicted)) +
    ggplot2::geom_contour_filled(bins = 12) +
    ggplot2::labs(x = x_var, y = y_var, fill = "预测响应", title = title) +
    ggplot2::theme_minimal(base_size = 12)

  if (!is.null(observed)) {
    p <- p + ggplot2::geom_point(data = observed, ggplot2::aes(x = .data[[x_var]], y = .data[[y_var]]), inherit.aes = FALSE, size = 1.8, color = "black")
  }
  p
}

doe_save_rsm_surface <- function(model, output_file, x_var = "x1", y_var = "x2", fixed = list(x3 = 0), title = "3D 响应面图") {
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


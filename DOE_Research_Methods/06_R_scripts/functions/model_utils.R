# model_utils.R
# DOE 项目通用模型结果整理函数。

doe_tidy_anova <- function(fit) {
  tab <- as.data.frame(anova(fit))
  tab$term <- rownames(tab)
  rownames(tab) <- NULL
  tab <- tab[, c("term", setdiff(names(tab), "term"))]
  names(tab) <- make.names(names(tab))
  tab
}

doe_tidy_lm <- function(fit, conf_int = TRUE) {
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

doe_model_fit_metrics <- function(fit) {
  s <- summary(fit)
  data.frame(
    metric = c("R_squared", "Adjusted_R_squared", "Residual_SE"),
    value = c(s$r.squared, s$adj.r.squared, s$sigma),
    stringsAsFactors = FALSE
  )
}

doe_lack_of_fit_table <- function(data, fit, response_col, factor_cols) {
  group_key <- interaction(data[factor_cols], drop = TRUE)
  group_mean <- ave(data[[response_col]], group_key, FUN = function(x) mean(x, na.rm = TRUE))

  pure_error_ss <- sum((data[[response_col]] - group_mean)^2)
  pure_error_df <- nrow(data) - length(unique(group_key))
  residual_ss <- sum(resid(fit)^2)
  residual_df <- df.residual(fit)
  lof_ss <- residual_ss - pure_error_ss
  lof_df <- residual_df - pure_error_df

  if (lof_df > 0 && pure_error_df > 0 && pure_error_ss > 0) {
    lof_ms <- lof_ss / lof_df
    pure_ms <- pure_error_ss / pure_error_df
    lof_f <- lof_ms / pure_ms
    lof_p <- pf(lof_f, lof_df, pure_error_df, lower.tail = FALSE)
  } else {
    lof_ms <- NA_real_
    pure_ms <- NA_real_
    lof_f <- NA_real_
    lof_p <- NA_real_
  }

  data.frame(
    source = c("Lack_of_fit", "Pure_error"),
    df = c(lof_df, pure_error_df),
    ss = c(lof_ss, pure_error_ss),
    ms = c(lof_ms, pure_ms),
    F_value = c(lof_f, NA_real_),
    p_value = c(lof_p, NA_real_)
  )
}

doe_significant_terms <- function(coef_table, alpha = 0.05, exclude_intercept = TRUE) {
  if (is.null(coef_table) || !"p.value" %in% names(coef_table)) return(coef_table[0, , drop = FALSE])
  out <- coef_table[!is.na(coef_table$p.value) & coef_table$p.value < alpha, , drop = FALSE]
  if (exclude_intercept && "term" %in% names(out)) out <- out[out$term != "(Intercept)", , drop = FALSE]
  out
}

doe_effect_table <- function(coef_table, terms) {
  out <- coef_table[coef_table$term %in% terms, , drop = FALSE]
  out$abs_estimate <- abs(out$estimate)
  out$direction <- ifelse(
    out$estimate > 0,
    "正向：高水平提高响应",
    ifelse(out$estimate < 0, "负向：高水平降低响应", "接近 0")
  )
  out[order(out$abs_estimate, decreasing = TRUE), , drop = FALSE]
}


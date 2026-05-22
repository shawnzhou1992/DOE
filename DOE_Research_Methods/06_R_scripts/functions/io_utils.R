# io_utils.R
# DOE 项目通用输入输出工具函数。
# 这些函数只封装文件读取、路径校验和输出命名，不包含统计建模逻辑。

doe_is_absolute_path <- function(path) {
  grepl("^[A-Za-z]:[/\\\\]|^/", path)
}

doe_resolve_input_path <- function(path, project_dir) {
  if (is.null(path) || is.na(path) || path == "") return(path)
  if (doe_is_absolute_path(path)) return(normalizePath(path, winslash = "/", mustWork = FALSE))
  if (file.exists(path)) return(normalizePath(path, winslash = "/", mustWork = FALSE))
  candidate <- file.path(project_dir, path)
  if (file.exists(candidate)) return(normalizePath(candidate, winslash = "/", mustWork = FALSE))
  path
}

doe_resolve_output_dir <- function(path, project_dir) {
  if (is.null(path) || is.na(path) || path == "") return(NULL)
  if (doe_is_absolute_path(path)) return(normalizePath(path, winslash = "/", mustWork = FALSE))
  project_name <- basename(project_dir)
  if (grepl(paste0("^", project_name, "([/\\\\]|$)"), path)) {
    return(normalizePath(file.path(dirname(project_dir), path), winslash = "/", mustWork = FALSE))
  }
  normalizePath(file.path(project_dir, path), winslash = "/", mustWork = FALSE)
}

doe_assert_file_exists <- function(path, label = "输入文件") {
  if (!file.exists(path)) {
    stop(label, "不存在：", path, call. = FALSE)
  }
  invisible(path)
}

doe_read_csv <- function(path, check_names = FALSE, label = "输入文件") {
  doe_assert_file_exists(path, label = label)
  read.csv(path, check.names = check_names)
}

doe_assert_columns <- function(data, cols, context = "输入数据") {
  missing_cols <- setdiff(cols, names(data))
  if (length(missing_cols) > 0) {
    stop(context, "缺少必需列：", paste(missing_cols, collapse = "、"), "。", call. = FALSE)
  }
  invisible(TRUE)
}

doe_assert_response_column <- function(data, response, numeric = TRUE) {
  if (!response %in% names(data)) {
    stop("响应变量列不存在：", response, "。请用 --response 指定 CSV 中已有的响应列。", call. = FALSE)
  }
  if (numeric && !is.numeric(data[[response]])) {
    stop("响应变量列必须为数值型：", response, call. = FALSE)
  }
  invisible(TRUE)
}

doe_create_dir <- function(path) {
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  normalizePath(path, winslash = "/", mustWork = FALSE)
}

doe_create_output_dirs <- function(project_dir, user_outdir = NULL) {
  if (!is.null(user_outdir)) {
    out <- doe_create_dir(user_outdir)
    return(list(table_dir = out, figure_dir = out, report_dir = out))
  }

  dirs <- list(
    table_dir = file.path(project_dir, "08_outputs", "tables"),
    figure_dir = file.path(project_dir, "08_outputs", "figures"),
    report_dir = file.path(project_dir, "08_outputs", "reports")
  )
  lapply(dirs, doe_create_dir)
  dirs
}

doe_output_path <- function(outdir, prefix, suffix, ext = NULL) {
  if (!is.null(ext) && ext != "") {
    ext <- sub("^\\.", "", ext)
    suffix <- paste0(suffix, ".", ext)
  }
  file.path(outdir, paste0(prefix, "_", suffix))
}

doe_write_csv <- function(data, outdir, prefix, suffix) {
  path <- doe_output_path(outdir, prefix, suffix, "csv")
  write.csv(data, path, row.names = FALSE)
  invisible(path)
}

doe_write_lines <- function(text, outdir, prefix, suffix = "interpretation") {
  path <- doe_output_path(outdir, prefix, suffix, "txt")
  writeLines(text, path, useBytes = TRUE)
  invisible(path)
}


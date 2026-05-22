# cli_utils.R
# DOE 项目通用命令行与脚本路径工具函数。

doe_get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  if (length(file_arg) > 0) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[1]), winslash = "/", mustWork = TRUE)))
  }

  if (basename(getwd()) == "06_R_scripts") {
    return(normalizePath(getwd(), winslash = "/"))
  }

  candidate <- file.path(getwd(), "DOE_Research_Methods", "06_R_scripts")
  if (dir.exists(candidate)) {
    return(normalizePath(candidate, winslash = "/"))
  }

  candidate <- file.path(getwd(), "06_R_scripts")
  if (dir.exists(candidate)) {
    return(normalizePath(candidate, winslash = "/"))
  }

  normalizePath(getwd(), winslash = "/")
}

doe_parse_cli_args <- function(defaults) {
  args <- commandArgs(trailingOnly = TRUE)
  result <- defaults
  if (length(args) == 0) return(result)

  supported <- paste(paste0("--", names(result)), collapse = "、")
  i <- 1
  while (i <= length(args)) {
    arg <- args[[i]]
    if (!startsWith(arg, "--")) {
      stop("命令行参数格式错误：", arg, "。参数名应以 -- 开头。", call. = FALSE)
    }

    if (grepl("=", arg, fixed = TRUE)) {
      parts <- strsplit(sub("^--", "", arg), "=", fixed = TRUE)[[1]]
      key <- parts[[1]]
      value <- paste(parts[-1], collapse = "=")
    } else {
      key <- sub("^--", "", arg)
      if (i == length(args) || startsWith(args[[i + 1]], "--")) {
        stop("参数 --", key, " 缺少取值。", call. = FALSE)
      }
      value <- args[[i + 1]]
      i <- i + 1
    }

    if (!key %in% names(result)) {
      stop("未知参数 --", key, "。支持参数：", supported, "。", call. = FALSE)
    }

    result[[key]] <- value
    i <- i + 1
  }

  result
}

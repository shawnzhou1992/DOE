# 07_generate_report.R
# 输入数据格式：
#   --type screening/rsm/robustness
#   --data 输入 CSV 文件路径；若不提供，则按 type 使用 07_data_templates 中的默认模板数据
#   --response 响应变量列名；默认 response
#   --outdir 报告输出目录；默认 08_outputs/reports/<type>_auto_report
#   --format html/docx；默认 html
# 输出：
#   1) 自动调用对应分析脚本，在 outdir/analysis_outputs 中生成统计表、图形和解释文本
#   2) 使用 06_R_scripts/templates 中的 R Markdown 模板生成 HTML 或 Word 报告
#   3) 若缺少 pandoc，html 使用内置轻量渲染器降级生成，docx 给出清晰提示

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

html_escape <- function(x) {
  x <- as.character(x)
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub('"', "&quot;", x, fixed = TRUE)
  x
}

read_csv_optional <- function(path) {
  if (!file.exists(path)) return(NULL)
  read.csv(path, check.names = FALSE)
}

table_to_html <- function(dat, caption = NULL, max_rows = 40) {
  if (is.null(dat)) return("<p class=\"note\">未找到对应表格文件。</p>")
  if (nrow(dat) > max_rows) dat <- dat[seq_len(max_rows), , drop = FALSE]
  header <- paste0("<th>", html_escape(names(dat)), "</th>", collapse = "")
  rows <- apply(dat, 1, function(row) {
    paste0("<tr>", paste0("<td>", html_escape(row), "</td>", collapse = ""), "</tr>")
  })
  cap <- if (!is.null(caption)) paste0("<div class=\"caption\">", html_escape(caption), "</div>") else ""
  paste0(cap, "<table><thead><tr>", header, "</tr></thead><tbody>", paste(rows, collapse = "\n"), "</tbody></table>")
}

image_to_html <- function(path, outdir, alt) {
  if (!file.exists(path)) return("<p class=\"note\">未找到对应图形文件。</p>")
  rel <- paste0("analysis_outputs/", utils::URLencode(basename(path), reserved = TRUE))
  paste0("<figure><img src=\"", rel, "\" alt=\"", html_escape(alt), "\"><figcaption>", html_escape(alt), "</figcaption></figure>")
}

infer_screening_factors <- function(dat) {
  meta <- unique(c("run_order", "standard_order", "batch", "replicate", grep("^response", names(dat), value = TRUE)))
  cols <- setdiff(names(dat), meta)
  cols[vapply(dat[cols], is.numeric, logical(1))]
}

write_fallback_html_report <- function(type, data_path, response_col, outdir, analysis_dir, prefix, report_path) {
  dat <- read.csv(data_path, check.names = FALSE)
  now <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

  if (type == "screening") {
    anova <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_anova.csv")))
    effects <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_effects.csv")))
    factors <- infer_screening_factors(dat)
    sig <- if (!is.null(effects) && "p.value" %in% names(effects)) effects[!is.na(effects$p.value) & effects$p.value < 0.05, , drop = FALSE] else data.frame()
    key_text <- if (nrow(sig) > 0) {
      paste("显著或优先关注因素：", paste(sig$term, collapse = "、"))
    } else {
      "未按 p < 0.05 识别出显著因素，应结合效应大小、混杂风险和研发机理选择下一轮因素。"
    }
    model_formula <- paste(response_col, "~", paste(c(factors, "batch"), collapse = " + "))
    body <- c(
      "<h2>研究目的</h2><p>通过筛选设计识别影响响应变量的候选关键因素，为后续优化或确认实验缩小因素范围。</p>",
      "<h2>DOE 设计类型</h2><p>筛选设计，适用于因素较多、目标是判断主效应方向和优先级的研发阶段。</p>",
      "<h2>数据结构</h2>",
      table_to_html(data.frame(column = names(dat), class = vapply(dat, function(x) class(x)[1], character(1))), "输入数据列结构"),
      "<h2>模型公式</h2>", paste0("<pre>", html_escape(model_formula), "</pre>"),
      "<h2>ANOVA 或回归结果</h2>", table_to_html(anova, "ANOVA 表"), table_to_html(effects, "因素效应排序"),
      "<h2>关键图形</h2>",
      image_to_html(file.path(analysis_dir, paste0(prefix, "_main_effect_plot.png")), outdir, "主效应图"),
      image_to_html(file.path(analysis_dir, paste0(prefix, "_pareto_plot.png")), outdir, "Pareto 图"),
      image_to_html(file.path(analysis_dir, paste0(prefix, "_half_normal_plot.png")), outdir, "半正态图"),
      "<h2>统计解释</h2>", paste0("<p>", html_escape(key_text), "</p>"),
      "<h2>研发结论</h2><p>优先将效应较大、方向稳定且符合机理的因素带入下一轮优化；若当前设计存在混杂，应通过补充实验或折叠设计确认。</p>",
      "<h2>确认实验建议</h2><p>建议围绕入选因素设置独立确认实验，并保留中心点或重复点估计实验误差。</p>"
    )
  } else if (type == "rsm") {
    anova <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_anova.csv")))
    coef <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_coefficients.csv")))
    fit <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_model_fit_metrics.csv")))
    lof <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_lack_of_fit_test.csv")))
    best <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_predicted_best_condition.csv")))
    body <- c(
      "<h2>研究目的</h2><p>在已筛选出的关键连续因素范围内拟合二次响应面模型，寻找响应最优区域并判断模型能否支持下一轮确认实验。</p>",
      "<h2>DOE 设计类型</h2><p>响应面优化设计，适用于需要估计一次项、交互项和二次曲率的研发阶段。</p>",
      "<h2>数据结构</h2>",
      table_to_html(data.frame(column = names(dat), class = vapply(dat, function(x) class(x)[1], character(1))), "输入数据列结构"),
      "<h2>模型公式</h2><pre>response_value ~ SO(x1, x2, x3)</pre>",
      "<h2>ANOVA 或回归结果</h2>", table_to_html(anova, "ANOVA 表"), table_to_html(coef, "二次模型回归系数"), table_to_html(fit, "模型拟合指标"), table_to_html(lof, "失拟检验"),
      "<h2>关键图形</h2>",
      image_to_html(file.path(analysis_dir, paste0(prefix, "_residual_diagnostics.png")), outdir, "残差诊断图"),
      image_to_html(file.path(analysis_dir, paste0(prefix, "_contour_x1_x2.png")), outdir, "等高线图"),
      image_to_html(file.path(analysis_dir, paste0(prefix, "_3d_surface_x1_x2.png")), outdir, "3D 响应面图"),
      "<h2>统计解释</h2><p>重点检查模型显著性、二次项/交互项、调整 R²、失拟检验和残差诊断。失拟不显著且残差模式可接受时，模型可用于设计空间内预测。</p>",
      "<h2>研发结论</h2>", table_to_html(best, "预测最优编码条件"),
      "<h2>确认实验建议</h2><p>建议在预测最优点及其邻近条件设置至少 3 次重复确认，并比较预测值、实测均值和置信区间。</p>"
    )
  } else {
    condition <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_condition_summary.csv")))
    noise <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_noise_summary.csv")))
    anova <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_mean_model_anova.csv")))
    coef <- read_csv_optional(file.path(analysis_dir, paste0(prefix, "_mean_model_coefficients.csv")))
    robust_count <- if (!is.null(condition) && "robust_flag" %in% names(condition)) sum(condition$robust_flag %in% c(TRUE, "TRUE")) else NA_integer_
    body <- c(
      "<h2>研究目的</h2><p>验证推荐工艺条件附近的小范围因素波动和噪声条件是否会造成响应水平或波动不可接受。</p>",
      "<h2>DOE 设计类型</h2><p>稳健性研究，关注均值、标准差、CV 和噪声敏感性。</p>",
      "<h2>数据结构</h2>",
      table_to_html(data.frame(column = names(dat), class = vapply(dat, function(x) class(x)[1], character(1))), "输入数据列结构"),
      "<h2>模型公式</h2><pre>response_value ~ temperature_shift * pH_shift + noise_condition</pre>",
      "<h2>ANOVA 或回归结果</h2>", table_to_html(condition, "条件均值、标准差和 CV"), table_to_html(noise, "噪声条件汇总"), table_to_html(anova, "均值模型 ANOVA"), table_to_html(coef, "均值模型系数"),
      "<h2>关键图形</h2>",
      image_to_html(file.path(analysis_dir, paste0(prefix, "_mean_cv_plot.png")), outdir, "均值-CV 稳健性判断图"),
      image_to_html(file.path(analysis_dir, paste0(prefix, "_noise_boxplot.png")), outdir, "噪声条件箱线图"),
      "<h2>统计解释</h2>", paste0("<p>满足稳健阈值的候选条件数量：", html_escape(robust_count), "。应同时考察响应均值和 CV，不能只依据平均值判断稳健。</p>"),
      "<h2>研发结论</h2><p>若候选条件在扰动和噪声下仍满足规格与 CV 阈值，可进入跨批次或放大确认；若 CV 偏高，应收窄控制范围或重新优化。</p>",
      "<h2>确认实验建议</h2><p>建议在推荐条件下跨批次、跨设备或跨操作者重复验证，并将 CV 与历史过程能力进行比较。</p>"
    )
  }

  interpretation_file <- file.path(analysis_dir, paste0(prefix, "_interpretation.txt"))
  interpretation_html <- if (file.exists(interpretation_file)) {
    paste0("<h2>脚本解释提示</h2><pre>", html_escape(paste(readLines(interpretation_file, warn = FALSE), collapse = "\n")), "</pre>")
  } else {
    ""
  }

  html <- c(
    "<!doctype html>",
    "<html lang=\"zh-CN\">",
    "<head>",
    "<meta charset=\"utf-8\">",
    "<title>DOE 自动分析报告</title>",
    "<style>",
    "body{font-family:-apple-system,BlinkMacSystemFont,'Segoe UI','Microsoft YaHei',Arial,sans-serif;line-height:1.65;color:#222;margin:32px auto;max-width:1080px;padding:0 24px;}",
    "h1{font-size:28px;border-bottom:2px solid #1B6A6F;padding-bottom:8px;} h2{margin-top:32px;color:#1B6A6F;} table{border-collapse:collapse;width:100%;font-size:13px;margin:12px 0 24px;} th,td{border:1px solid #ddd;padding:6px 8px;text-align:left;} th{background:#f3f7f7;} pre{background:#f7f7f7;padding:12px;overflow:auto;} figure{margin:20px 0;} img{max-width:100%;height:auto;border:1px solid #ddd;} figcaption,.caption{font-weight:600;margin:8px 0;} .note{color:#777;} .meta{color:#555;background:#f7f7f7;padding:12px;}",
    "</style>",
    "</head>",
    "<body>",
    paste0("<h1>", html_escape(toupper(type)), " DOE 自动分析报告</h1>"),
    paste0("<div class=\"meta\"><strong>生成时间：</strong>", html_escape(now), "<br><strong>输入数据：</strong>", html_escape(data_path), "<br><strong>响应变量：</strong>", html_escape(response_col), "<br><strong>渲染方式：</strong>未检测到 pandoc，使用内置 HTML 降级渲染。</div>"),
    body,
    interpretation_html,
    "</body></html>"
  )

  con <- file(report_path, open = "w", encoding = "UTF-8")
  on.exit(close(con), add = TRUE)
  writeLines(html, con = con, useBytes = TRUE)
  report_path
}

script_dir <- doe_get_script_dir()
project_dir <- normalizePath(file.path(script_dir, ".."), winslash = "/", mustWork = FALSE)
local_lib <- file.path(project_dir, "09_R_library")
dir.create(local_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(unique(c(normalizePath(local_lib, winslash = "/", mustWork = FALSE), .libPaths())))
source(file.path(script_dir, "functions", "io_utils.R"), encoding = "UTF-8")
source(file.path(script_dir, "functions", "report_text_utils.R"), encoding = "UTF-8")

cli <- doe_parse_cli_args(list(
  type = "screening",
  data = "",
  response = "response",
  outdir = "",
  format = "html"
))

type <- tolower(cli$type)
report_format <- tolower(cli$format)
if (!type %in% c("screening", "rsm", "robustness")) {
  stop("报告类型不支持：", cli$type, "。请使用 screening、rsm 或 robustness。", call. = FALSE)
}
if (!report_format %in% c("html", "docx")) {
  stop("报告格式不支持：", cli$format, "。请使用 html 或 docx。", call. = FALSE)
}

type_config <- list(
  screening = list(
    script = file.path(script_dir, "02_screening_analysis.R"),
    template = file.path(script_dir, "templates", "screening_report.Rmd"),
    default_data = file.path(project_dir, "07_data_templates", "screening_data_template.csv"),
    prefix = "screening_auto"
  ),
  rsm = list(
    script = file.path(script_dir, "04_rsm_analysis.R"),
    template = file.path(script_dir, "templates", "rsm_report.Rmd"),
    default_data = file.path(project_dir, "07_data_templates", "rsm_data_template.csv"),
    prefix = "rsm_auto"
  ),
  robustness = list(
    script = file.path(script_dir, "05_robustness_analysis.R"),
    template = file.path(script_dir, "templates", "robustness_report.Rmd"),
    default_data = file.path(project_dir, "07_data_templates", "robustness_data_template.csv"),
    prefix = "robustness_auto"
  )
)[[type]]

data_path <- if (cli$data == "") type_config$default_data else doe_resolve_input_path(cli$data, project_dir)
response_col <- cli$response
outdir <- doe_resolve_output_dir(cli$outdir, project_dir)
if (is.null(outdir)) outdir <- file.path(project_dir, "08_outputs", "reports", paste0(type, "_auto_report"))
outdir <- normalizePath(outdir, winslash = "/", mustWork = FALSE)
analysis_dir <- file.path(outdir, "analysis_outputs")
dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
dir.create(analysis_dir, recursive = TRUE, showWarnings = FALSE)

doe_assert_file_exists(data_path, label = "输入数据文件")
if (!file.exists(type_config$template)) {
  stop("报告模板不存在：", type_config$template, call. = FALSE)
}
data_header <- read.csv(data_path, nrows = 1, check.names = FALSE)
doe_assert_response_column(data_header, response_col, numeric = FALSE)

if (!requireNamespace("rmarkdown", quietly = TRUE)) {
  cat("未检测到 rmarkdown 包，无法渲染 R Markdown 报告。\n")
  cat("请先运行：Rscript DOE_Research_Methods/06_R_scripts/00_install_packages.R\n")
  cat("或手动安装：install.packages('rmarkdown')\n")
  quit(status = 1)
}

pandoc_ok <- rmarkdown::pandoc_available()
if (!pandoc_ok && report_format == "docx") {
  cat("未检测到 pandoc，无法生成 Word/docx 报告。\n")
  cat("请安装 Pandoc，或改用 --format html 生成 HTML 报告。\n")
  cat("当前脚本在缺少 pandoc 时会对 HTML 使用内置轻量渲染器，但 docx 必须依赖 pandoc。\n")
  quit(status = 1)
}

prefix <- type_config$prefix
rscript <- file.path(R.home("bin"), "Rscript")
analysis_args <- c(
  type_config$script,
  "--data", data_path,
  "--response", response_col,
  "--outdir", analysis_dir,
  "--prefix", prefix
)

cat("正在运行对应 DOE 分析脚本：", basename(type_config$script), "\n", sep = "")
analysis_output <- system2(rscript, args = analysis_args, stdout = TRUE, stderr = TRUE)
analysis_status <- attr(analysis_output, "status")
if (!is.null(analysis_status) && analysis_status != 0) {
  cat(paste(analysis_output, collapse = "\n"), "\n", sep = "")
  stop("分析脚本运行失败，请先根据上方信息修正输入数据或参数。", call. = FALSE)
}

report_file <- file.path(outdir, paste0(type, "_doe_report.", report_format))

if (pandoc_ok) {
  output_format <- if (report_format == "html") "html_document" else "word_document"
  cat("检测到 pandoc，使用 rmarkdown::render 渲染报告。\n")
  rendered <- tryCatch(
    rmarkdown::render(
      input = type_config$template,
      output_format = output_format,
      output_file = basename(report_file),
      output_dir = outdir,
      params = list(
        data = data_path,
        response = response_col,
        analysis_dir = analysis_dir,
        prefix = prefix,
        generated_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
        script_output = paste(analysis_output, collapse = "\n")
      ),
      envir = new.env(parent = globalenv()),
      quiet = TRUE
    ),
    error = function(e) {
      stop("R Markdown 渲染失败：", conditionMessage(e), call. = FALSE)
    }
  )
  report_file <- normalizePath(rendered, winslash = "/", mustWork = FALSE)
} else {
  cat("未检测到 pandoc，HTML 报告将使用内置轻量渲染器生成；如需标准 R Markdown 或 Word 输出，请安装 pandoc。\n")
  report_file <- write_fallback_html_report(
    type = type,
    data_path = data_path,
    response_col = response_col,
    outdir = outdir,
    analysis_dir = analysis_dir,
    prefix = prefix,
    report_path = report_file
  )
}

cat("自动报告生成完成：", normalizePath(report_file, winslash = "/", mustWork = FALSE), "\n")

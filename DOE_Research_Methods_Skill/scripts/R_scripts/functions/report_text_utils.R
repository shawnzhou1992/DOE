# report_text_utils.R
# DOE 项目通用报告解释文本函数。

doe_confirmation_advice <- function(type = c("screening", "rsm", "robustness")) {
  type <- match.arg(type)
  switch(
    type,
    screening = paste(
      "建议对入选因素设置独立确认实验。",
      "若筛选设计存在混杂，应采用折叠设计、补充重复点或小型全因子实验确认关键因素。"
    ),
    rsm = paste(
      "建议在预测最优点及其邻近条件设置重复确认实验。",
      "确认实验应比较预测值、实测均值、置信区间和是否满足研发规格。"
    ),
    robustness = paste(
      "建议在稳健候选条件下开展跨批次、跨设备或跨操作者确认实验。",
      "确认实验应持续报告均值、标准差、CV 和超规格风险。"
    )
  )
}

doe_screening_interpretation <- function(data_path, model_formula, response_col, effect_table, top_n = 3) {
  top_effects <- head(effect_table, top_n)
  c(
    "筛选设计解释提示",
    "================",
    paste0("输入数据：", data_path),
    paste0("模型公式：", paste(deparse(model_formula), collapse = " ")),
    "",
    paste0("效应排序前 ", top_n, " 位："),
    paste0(
      seq_len(nrow(top_effects)), ". ",
      top_effects$term,
      "；估计系数 = ", round(top_effects$estimate, 3),
      "；方向 = ", top_effects$direction
    ),
    "",
    "研发解释模板：",
    paste0(
      "本轮筛选设计的目标是识别影响 ", response_col,
      " 的候选关键因素。线性模型显示，效应较大的因素应优先进入下一轮确认或优化实验。",
      "若当前设计为部分因子或 PB 设计，应结合别名结构解释，不应直接把显著因素作为最终工艺结论。"
    ),
    "",
    "报告建议：",
    "1. 报告因素效应大小和方向，而不是只报告 P 值。",
    "2. 对效应较大的因素，结合研发机理判断是否保留。",
    "3. 对可能混杂的因素，建议追加确认实验或折叠设计。",
    "",
    doe_confirmation_advice("screening")
  )
}

doe_rsm_interpretation <- function(model_summary, lof_p, response_col, best_condition, canonical_text = character()) {
  c(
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
    paste(
      "二次响应面模型用于判断关键连续因素的线性效应、交互作用和曲率。",
      "若 lack-of-fit 不显著且残差诊断可接受，可使用模型在设计空间内预测推荐条件。",
      "若最优条件靠近边界或预测区间较宽，应增加确认实验或扩展设计空间。"
    ),
    "",
    doe_confirmation_advice("rsm"),
    "",
    canonical_text
  )
}

doe_robustness_interpretation <- function(spec_lower, cv_limit, best_text) {
  c(
    "稳健性分析结论模板",
    "================",
    paste0("规格下限 spec_lower = ", spec_lower),
    paste0("CV 阈值 cv_limit = ", cv_limit),
    best_text,
    "",
    "研发解释模板：",
    paste(
      "稳健性研究不能只看平均响应，还要看小范围因素波动和噪声条件下的响应波动。",
      "若某条件平均响应较高但 CV 较大，说明该条件可能对噪声敏感。",
      "稳健候选条件应同时满足响应水平和波动要求，并通过确认实验覆盖批次、设备或环境差异。"
    ),
    "",
    "报告建议：",
    "1. 报告每个条件的均值、标准差和 CV。",
    "2. 说明噪声因素是否造成系统性响应变化。",
    "3. 若不存在稳健候选条件，应建议缩小工艺波动或重新优化控制因素。",
    "",
    doe_confirmation_advice("robustness")
  )
}


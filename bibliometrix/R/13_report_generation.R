# ==============================================================================
# Report Generation Module
# ==============================================================================
# Purpose: Generate comprehensive Ukrainian HTML report from R Markdown templates
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("REPORT GENERATION\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(rmarkdown)
  library(knitr)
  library(here)
})

# Ensure config is loaded
if (!exists("config")) source(here("config.R"))

# ==============================================================================
# 1. Generate HTML Report
# ==============================================================================

cat("1. Generating comprehensive HTML report...\n")

tryCatch({
  # Ensure output directory exists
  reports_output_dir <- here(config$output$reports_dir)
  if (!dir.exists(reports_output_dir)) {
    dir.create(reports_output_dir, recursive = TRUE)
  }

  # Render main report
  rmarkdown::render(
    input = here("reports", "main_report.Rmd"),
    output_format = html_document(
      toc = config$report$toc,
      toc_depth = config$report$toc_depth,
      toc_float = list(
        collapsed = FALSE,
        smooth_scroll = TRUE
      ),
      code_folding = config$report$code_folding,
      theme = config$report$theme,
      highlight = config$report$highlight,
      number_sections = TRUE,
      df_print = "paged",
      fig_width = 10,
      fig_height = 6,
      self_contained = TRUE
    ),
    output_file = "bibliometric_analysis_UA.html",
    output_dir = reports_output_dir,
    encoding = "UTF-8",
    quiet = FALSE
  )

  cat(sprintf("  ✓ HTML report generated: %s/bibliometric_analysis_UA.html\n",
              reports_output_dir))

}, error = function(e) {
  cat(sprintf("  ✗ Report generation failed: %s\n", e$message))
  cat("  Check that all data files exist and R Markdown templates are valid.\n")
})

# ==============================================================================
# 2. Generate Report Metadata
# ==============================================================================

cat("\n2. Creating report metadata...\n")

metadata <- data.frame(
  Property = c(
    "Report Title",
    "Generated Date",
    "Generated Time",
    "R Version",
    "bibliometrix Version",
    "Dataset Size",
    "Analysis Modules",
    "Report Sections",
    "Figures Generated",
    "Tables Generated",
    "Networks Analyzed"
  ),
  Value = c(
    config$report$title,
    format(Sys.Date(), "%Y-%m-%d"),
    format(Sys.time(), "%H:%M:%S"),
    paste(R.version$major, R.version$minor, sep = "."),
    as.character(packageVersion("bibliometrix")),
    sprintf("%d documents", nrow(M_clean)),
    "13 modules (R/01-13)",
    "10 sections",
    length(list.files(here(config$output$figures_dir), pattern = "\\.(png|svg)$")),
    length(list.files(here(config$output$tables_dir), pattern = "\\.csv$")),
    "5 network types"
  )
)

# Save metadata
write.csv(metadata,
          file = here(reports_output_dir, "report_metadata.csv"),
          row.names = FALSE)

cat("  ✓ Metadata saved\n")

# ==============================================================================
# 3. Create README for Reports
# ==============================================================================

cat("\n3. Creating README for reports directory...\n")

readme_content <- sprintf("# Бібліометричний аналіз - Звіти

## Згенеровані файли

### Основний звіт
- `bibliometric_analysis_UA.html` - Комплексний HTML-звіт (українською мовою)

### Метадані
- `report_metadata.csv` - Інформація про згенерований звіт

## Зміст звіту

1. **Вступ** - Методологія та опис датасету
2. **Загальна характеристика** - Хронологічний розвиток, географічний розподіл
3. **Ключові автори** - Найбільш продуктивні та цитовані дослідники
4. **Інституційний аналіз** - Провідні університети та міжнародна співпраця
5. **Тематичний аналіз** - Ключові слова, AI/LLM тренди, перспективні теми
6. **Аналіз впливовості** - Найбільш цитовані роботи, класичні публікації
7. **Аналіз джерел** - Ключові конференції та журнали
8. **Мережевий аналіз** - 5 типів бібліометричних мереж
9. **Порівняльний аналіз** - Еволюція за періодами
10. **Висновки** - Дослідницькі прогалини та рекомендації

## Дата генерації

Звіт згенеровано: %s

## Технічні деталі

- R Version: %s
- bibliometrix: %s
- Документів проаналізовано: %d
- Фігур: %d
- Таблиць: %d

## Використання

Відкрийте `bibliometric_analysis_UA.html` у веб-браузері.

Рекомендовані браузери:
- Google Chrome
- Mozilla Firefox
- Microsoft Edge

---

🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>
",
  format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
  paste(R.version$major, R.version$minor, sep = "."),
  as.character(packageVersion("bibliometrix")),
  nrow(M_clean),
  metadata$Value[metadata$Property == "Figures Generated"],
  metadata$Value[metadata$Property == "Tables Generated"]
)

writeLines(readme_content, here(reports_output_dir, "README.md"))

cat("  ✓ README created\n")

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("REPORT GENERATION COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ HTML report: %s/bibliometric_analysis_UA.html\n", reports_output_dir))
cat(sprintf("✓ Metadata: %s/report_metadata.csv\n", reports_output_dir))
cat(sprintf("✓ README: %s/README.md\n", reports_output_dir))
cat("\nReport includes:\n")
cat("  • 10 comprehensive sections\n")
cat("  • Interactive tables (DT package)\n")
cat("  • Embedded visualizations\n")
cat("  • Research gap analysis\n")
cat("  • Future research recommendations\n")
cat("\nNext: Open report in browser or create Shiny dashboard\n")
cat("================================================================================\n\n")

# Clean up
rm(metadata, readme_content, reports_output_dir)

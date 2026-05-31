# ==============================================================================
# Descriptive Statistics Module
# ==============================================================================
# Purpose: Generate general characteristics and trends of the dataset
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("DESCRIPTIVE STATISTICS ANALYSIS\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))

# Create results list
results_descriptive <- list()

# ==============================================================================
# 1. Annual Scientific Production
# ==============================================================================

cat("1. Analyzing annual scientific production...\n")

# Calculate annual production
annual_production <- M_clean %>%
  group_by(PY) %>%
  summarise(
    n_documents = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE)
  ) %>%
  arrange(PY)

# Calculate cumulative production
annual_production <- annual_production %>%
  mutate(cumulative = cumsum(n_documents))

# Calculate growth rate (year-over-year)
annual_production <- annual_production %>%
  mutate(
    growth_rate = (n_documents - lag(n_documents)) / lag(n_documents) * 100
  )

results_descriptive$annual_production <- annual_production

cat(sprintf("  ✓ Analyzed %d years of publication data\n", nrow(annual_production)))
cat(sprintf("  • Peak year: %d (%d documents)\n",
            annual_production$PY[which.max(annual_production$n_documents)],
            max(annual_production$n_documents)))
cat(sprintf("  • Average documents per year: %.1f\n",
            mean(annual_production$n_documents)))

# ==============================================================================
# 2. Growth Rate Analysis
# ==============================================================================

cat("\n2. Calculating growth rates...\n")

# Average annual growth rate (AAGR)
recent_5_years <- annual_production %>%
  filter(PY >= max(PY) - 4)

aagr_5year <- mean(recent_5_years$growth_rate, na.rm = TRUE)

# Overall growth statistics
growth_stats <- data.frame(
  Metric = c("Average Annual Growth Rate (5 years)",
             "Median Annual Growth",
             "Max Growth Year",
             "Max Growth Rate"),
  Value = c(
    sprintf("%.1f%%", aagr_5year),
    sprintf("%.1f%%", median(annual_production$growth_rate, na.rm = TRUE)),
    sprintf("%d", annual_production$PY[which.max(annual_production$growth_rate)]),
    sprintf("%.1f%%", max(annual_production$growth_rate, na.rm = TRUE))
  )
)

results_descriptive$growth_stats <- growth_stats

cat(sprintf("  ✓ 5-year average growth rate: %.1f%%\n", aagr_5year))

# ==============================================================================
# 3. Time Period Analysis
# ==============================================================================

cat("\n3. Analyzing time periods...\n")

period_stats <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  summarise(
    n_documents = n(),
    pct = n() / nrow(M_clean) * 100,
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE)
  ) %>%
  arrange(desc(n_documents))

results_descriptive$period_stats <- period_stats

cat("  Period distribution:\n")
for (i in 1:nrow(period_stats)) {
  cat(sprintf("    %s: %d docs (%.1f%%), avg %.1f cit/year\n",
              period_stats$TIME_PERIOD[i],
              period_stats$n_documents[i],
              period_stats$pct[i],
              period_stats$avg_citations_per_year[i]))
}

# ==============================================================================
# 4. Document Type Distribution
# ==============================================================================

cat("\n4. Analyzing document types...\n")

doc_type_stats <- M_clean %>%
  group_by(DT) %>%
  summarise(
    n = n(),
    pct = n() / nrow(M_clean) * 100,
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE)
  ) %>%
  arrange(desc(n))

results_descriptive$doc_type_stats <- doc_type_stats

cat("  Document type distribution:\n")
for (i in 1:nrow(doc_type_stats)) {
  cat(sprintf("    %s: %d (%.1f%%), avg %.1f citations\n",
              doc_type_stats$DT[i],
              doc_type_stats$n[i],
              doc_type_stats$pct[i],
              doc_type_stats$avg_citations[i]))
}

# ==============================================================================
# 5. Geographic Distribution
# ==============================================================================

cat("\n5. Analyzing geographic distribution...\n")

# bibliometrix provides country extraction
if ("AU_CO" %in% colnames(M_clean) && !all(is.na(M_clean$AU_CO))) {
  # Extract all countries (semicolon-separated)
  all_countries <- unlist(strsplit(M_clean$AU_CO, ";"))
  all_countries <- trimws(all_countries)
  all_countries <- all_countries[all_countries != "" & !is.na(all_countries)]

  country_stats <- as.data.frame(table(all_countries))
  colnames(country_stats) <- c("Country", "n_documents")
  country_stats <- country_stats %>%
    arrange(desc(n_documents)) %>%
    mutate(pct = n_documents / nrow(M_clean) * 100) %>%
    head(config$top_n$countries)

  results_descriptive$country_stats <- country_stats

  cat(sprintf("  ✓ Identified %d unique countries\n",
              length(unique(all_countries))))
  cat(sprintf("  • Top country: %s (%d documents)\n",
              country_stats$Country[1], country_stats$n_documents[1]))
} else {
  cat("  ⚠ Country information not available\n")
  results_descriptive$country_stats <- NULL
}

# ==============================================================================
# 6. Source Distribution
# ==============================================================================

cat("\n6. Analyzing source distribution...\n")

source_stats <- M_clean %>%
  filter(!is.na(SO) & SO != "") %>%
  group_by(SO) %>%
  summarise(
    n_documents = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE)
  ) %>%
  arrange(desc(n_documents)) %>%
  head(config$top_n$sources)

results_descriptive$source_stats <- source_stats

cat(sprintf("  ✓ Documents published in %d unique sources\n",
            length(unique(M_clean$SO[!is.na(M_clean$SO) & M_clean$SO != ""]))))
cat(sprintf("  • Top source: %s (%d documents)\n",
            source_stats$SO[1], source_stats$n_documents[1]))

# ==============================================================================
# 7. Language Analysis
# ==============================================================================

cat("\n7. Analyzing language distribution...\n")

if ("LA" %in% colnames(M_clean)) {
  lang_stats <- M_clean %>%
    group_by(LA) %>%
    summarise(
      n = n(),
      pct = n() / nrow(M_clean) * 100
    ) %>%
    arrange(desc(n))

  results_descriptive$lang_stats <- lang_stats

  cat("  Language distribution:\n")
  for (i in 1:nrow(lang_stats)) {
    cat(sprintf("    %s: %d (%.1f%%)\n",
                lang_stats$LA[i],
                lang_stats$n[i],
                lang_stats$pct[i]))
  }
} else {
  cat("  ⚠ Language information not available\n")
  results_descriptive$lang_stats <- NULL
}

# ==============================================================================
# 8. Collaboration Patterns
# ==============================================================================

cat("\n8. Analyzing collaboration patterns...\n")

# n_authors already calculated in preprocessing
# Just verify it exists
if (!"n_authors" %in% colnames(M_clean)) {
  library(stringr)
  M_clean <- M_clean %>%
    mutate(n_authors = str_count(AU, ";") + 1)
}

collab_stats <- M_clean %>%
  summarise(
    avg_authors = mean(n_authors, na.rm = TRUE),
    median_authors = median(n_authors, na.rm = TRUE),
    max_authors = max(n_authors, na.rm = TRUE),
    single_author = sum(n_authors == 1),
    multi_author = sum(n_authors > 1),
    pct_collaborative = sum(n_authors > 1) / n() * 100
  )

results_descriptive$collab_stats <- collab_stats

cat(sprintf("  • Average authors per document: %.1f\n", collab_stats$avg_authors))
cat(sprintf("  • Collaborative documents: %d (%.1f%%)\n",
            collab_stats$multi_author, collab_stats$pct_collaborative))
cat(sprintf("  • Single-author documents: %d\n", collab_stats$single_author))

# Author collaboration over time
collab_by_period <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  summarise(
    avg_authors = mean(n_authors, na.rm = TRUE),
    pct_collaborative = sum(n_authors > 1) / n() * 100
  )

results_descriptive$collab_by_period <- collab_by_period

# ==============================================================================
# 9. AI/LLM Trend Analysis
# ==============================================================================

cat("\n9. Analyzing AI/LLM trends over time...\n")

ai_trends <- M_clean %>%
  group_by(PY) %>%
  summarise(
    total_docs = n(),
    ai_docs = sum(IS_AI_RELATED),
    pct_ai = sum(IS_AI_RELATED) / n() * 100
  ) %>%
  arrange(PY)

results_descriptive$ai_trends <- ai_trends

# Recent AI surge
recent_years <- ai_trends %>% filter(PY >= 2020)
cat(sprintf("  • AI/LLM documents in recent years (2020+): %.1f%%\n",
            mean(recent_years$pct_ai)))

# ==============================================================================
# 10. Main Information Summary
# ==============================================================================

cat("\n10. Generating main information summary...\n")

# Use bibliometrix's biblioAnalysis for comprehensive stats
biblio_results <- biblioAnalysis(M_clean, sep = ";")

# Extract key metrics
main_info <- data.frame(
  Metric = c(
    "Documents",
    "Time span",
    "Annual growth rate %",
    "Document average age",
    "Average citations per doc",
    "References",
    "Keywords Plus (ID)",
    "Author's Keywords (DE)",
    "Authors",
    "Authors of single-authored docs",
    "Single-authored docs",
    "Co-Authors per Doc",
    "International co-authorships %",
    "Document types",
    "Sources (Journals, Books, etc)"
  ),
  Value = c(
    nrow(M_clean),
    sprintf("%d-%d", min(M_clean$PY), max(M_clean$PY)),
    sprintf("%.2f", aagr_5year),
    sprintf("%.1f", mean(M_clean$DOC_AGE, na.rm = TRUE)),
    sprintf("%.2f", mean(M_clean$TC, na.rm = TRUE)),
    length(unique(unlist(strsplit(M_clean$CR, ";")))),
    length(unique(unlist(strsplit(M_clean$ID, ";")))),
    length(unique(unlist(strsplit(M_clean$DE, ";")))),
    biblio_results$nAuthors,
    sum(M_clean$n_authors == 1),
    sum(M_clean$n_authors == 1),
    sprintf("%.2f", mean(M_clean$n_authors, na.rm = TRUE)),
    "N/A", # Would need country co-authorship analysis
    length(unique(M_clean$DT)),
    length(unique(M_clean$SO[!is.na(M_clean$SO) & M_clean$SO != ""]))
  )
)

results_descriptive$main_info <- main_info

cat("  ✓ Main information summary generated\n")

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving descriptive statistics results...\n")

# Create tables directory if needed
tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_descriptive, file = here(tables_dir, "descriptive_stats.rds"))

# Export key tables as CSV
write.csv(annual_production,
          file = here(tables_dir, "annual_production.csv"),
          row.names = FALSE)

write.csv(period_stats,
          file = here(tables_dir, "period_stats.csv"),
          row.names = FALSE)

write.csv(doc_type_stats,
          file = here(tables_dir, "document_types.csv"),
          row.names = FALSE)

write.csv(source_stats,
          file = here(tables_dir, "top_sources.csv"),
          row.names = FALSE)

write.csv(main_info,
          file = here(tables_dir, "main_information.csv"),
          row.names = FALSE)

if (!is.null(results_descriptive$country_stats)) {
  write.csv(results_descriptive$country_stats,
            file = here(tables_dir, "country_distribution.csv"),
            row.names = FALSE)
}

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("DESCRIPTIVE STATISTICS COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Analyzed %d documents spanning %d years\n",
            nrow(M_clean),
            max(M_clean$PY) - min(M_clean$PY) + 1))
cat(sprintf("✓ Generated 10 statistical analyses\n"))
cat(sprintf("✓ Identified key trends in AI/LLM adoption\n"))
cat(sprintf("✓ Results saved to: %s\n", config$output$tables_dir))
cat("\nKey findings:\n")
cat(sprintf("  • Peak publication year: %d\n",
            annual_production$PY[which.max(annual_production$n_documents)]))
cat(sprintf("  • 5-year growth rate: %.1f%%\n", aagr_5year))
cat(sprintf("  • Collaboration rate: %.1f%%\n", collab_stats$pct_collaborative))
cat(sprintf("  • AI-related documents: %.1f%%\n",
            sum(M_clean$IS_AI_RELATED) / nrow(M_clean) * 100))
cat("\nNext: Run R/04_author_analysis.R\n")
cat("================================================================================\n\n")

# Clean up
rm(annual_production, period_stats, doc_type_stats, source_stats,
   growth_stats, collab_stats, collab_by_period, ai_trends, main_info,
   biblio_results, tables_dir, aagr_5year, recent_5_years, recent_years)
if (exists("country_stats")) rm(country_stats, all_countries)
if (exists("lang_stats")) rm(lang_stats)
if (exists("i")) rm(i)

# ==============================================================================
# Impact Analysis Module
# ==============================================================================
# Purpose: Analyze citation patterns, impact metrics, and foundational papers
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("IMPACT & CITATION ANALYSIS\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(tidyr)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))

# Create results list
results_impact <- list()

# ==============================================================================
# 1. Top Cited Documents
# ==============================================================================

cat("1. Identifying top cited documents...\n")

top_cited <- M_clean %>%
  select(SR, AU, TI, PY, SO, TC, TC_PER_YEAR, DOC_AGE, IMPACT_CATEGORY) %>%
  arrange(desc(TC)) %>%
  head(config$top_n$documents * 2)  # Get more for analysis

results_impact$top_cited <- top_cited

cat(sprintf("  ✓ Identified top %d cited documents\n", nrow(top_cited)))
cat(sprintf("  • Most cited: %d citations (%d citations/year)\n",
            top_cited$TC[1],
            round(top_cited$TC_PER_YEAR[1])))

# Top cited by period
top_cited_by_period <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  slice_max(order_by = TC, n = 5) %>%
  select(TIME_PERIOD, SR, AU, TI, PY, TC, TC_PER_YEAR) %>%
  arrange(TIME_PERIOD, desc(TC))

results_impact$top_cited_by_period <- top_cited_by_period

# ==============================================================================
# 2. Most Cited per Year (Normalized Impact)
# ==============================================================================

cat("\n2. Analyzing normalized citation impact...\n")

# Top documents by citations per year (accounts for document age)
top_cited_normalized <- M_clean %>%
  filter(DOC_AGE > 0) %>%  # Exclude current year publications
  select(SR, AU, TI, PY, TC, TC_PER_YEAR, DOC_AGE) %>%
  arrange(desc(TC_PER_YEAR)) %>%
  head(config$top_n$documents)

results_impact$top_cited_normalized <- top_cited_normalized

cat(sprintf("  • Highest impact (normalized): %.1f citations/year\n",
            top_cited_normalized$TC_PER_YEAR[1]))

# ==============================================================================
# 3. Citation Distribution Analysis
# ==============================================================================

cat("\n3. Analyzing citation distribution...\n")

citation_stats <- M_clean %>%
  summarise(
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    sd_citations = sd(TC, na.rm = TRUE),
    min_citations = min(TC, na.rm = TRUE),
    max_citations = max(TC, na.rm = TRUE),
    # Quartiles
    q1 = quantile(TC, 0.25, na.rm = TRUE),
    q3 = quantile(TC, 0.75, na.rm = TRUE),
    # Papers with no citations
    uncited = sum(TC == 0),
    pct_uncited = sum(TC == 0) / n() * 100,
    # High impact papers (top 10%)
    high_impact = sum(TC >= quantile(TC, 0.90, na.rm = TRUE)),
    # h-index for the collection
    h_index = sum(sort(TC, decreasing = TRUE) >= seq_along(TC))
  )

results_impact$citation_stats <- citation_stats

cat(sprintf("  • Total citations: %d\n", citation_stats$total_citations))
cat(sprintf("  • Average: %.1f, Median: %.0f\n",
            citation_stats$avg_citations,
            citation_stats$median_citations))
cat(sprintf("  • Uncited documents: %d (%.1f%%)\n",
            citation_stats$uncited,
            citation_stats$pct_uncited))
cat(sprintf("  • Collection h-index: %d\n", citation_stats$h_index))

# Citation distribution by impact category
citation_by_category <- M_clean %>%
  group_by(IMPACT_CATEGORY) %>%
  summarise(
    n = n(),
    avg_citations = mean(TC, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    total_citations = sum(TC, na.rm = TRUE)
  ) %>%
  arrange(desc(avg_citations))

results_impact$citation_by_category <- citation_by_category

# ==============================================================================
# 4. Citation Trends Over Time
# ==============================================================================

cat("\n4. Analyzing citation trends over time...\n")

citation_trends <- M_clean %>%
  group_by(PY) %>%
  summarise(
    n_documents = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE)
  ) %>%
  arrange(PY)

results_impact$citation_trends <- citation_trends

cat("  ✓ Calculated citation trends across all publication years\n")

# ==============================================================================
# 5. Foundational/Classic Papers
# ==============================================================================

cat("\n5. Identifying foundational papers...\n")

# Foundational papers: old papers still highly cited
# Criteria: published before 2015, high normalized citations
foundational <- M_clean %>%
  filter(PY < 2015, TC_PER_YEAR >= quantile(TC_PER_YEAR, 0.75, na.rm = TRUE)) %>%
  select(SR, AU, TI, PY, TC, TC_PER_YEAR, DOC_AGE) %>%
  arrange(desc(TC_PER_YEAR))

results_impact$foundational_papers <- foundational

cat(sprintf("  ✓ Identified %d foundational papers\n", nrow(foundational)))

# ==============================================================================
# 6. Recent High-Impact Papers
# ==============================================================================

cat("\n6. Identifying recent high-impact papers...\n")

# Recent papers (last 5 years) with high early citations
recent_highimpact <- M_clean %>%
  filter(PY >= max(PY) - 5, TC_PER_YEAR >= 5) %>%
  select(SR, AU, TI, PY, TC, TC_PER_YEAR) %>%
  arrange(desc(TC_PER_YEAR))

results_impact$recent_highimpact <- recent_highimpact

cat(sprintf("  ✓ Identified %d recent high-impact papers\n",
            nrow(recent_highimpact)))

# ==============================================================================
# 7. Impact by Document Type
# ==============================================================================

cat("\n7. Analyzing impact by document type...\n")

impact_by_doctype <- M_clean %>%
  group_by(DT) %>%
  summarise(
    n = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE)
  ) %>%
  arrange(desc(avg_citations))

results_impact$impact_by_doctype <- impact_by_doctype

cat("  Impact by document type:\n")
for (i in 1:nrow(impact_by_doctype)) {
  cat(sprintf("    %s: %.1f avg citations (%d docs)\n",
              impact_by_doctype$DT[i],
              impact_by_doctype$avg_citations[i],
              impact_by_doctype$n[i]))
}

# ==============================================================================
# 8. Impact by Time Period
# ==============================================================================

cat("\n8. Comparing impact across time periods...\n")

impact_by_period <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  summarise(
    n = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE),
    h_index = sum(sort(TC, decreasing = TRUE) >= seq_along(TC))
  ) %>%
  arrange(desc(avg_citations_per_year))

results_impact$impact_by_period <- impact_by_period

cat("  Impact by time period:\n")
for (i in 1:nrow(impact_by_period)) {
  cat(sprintf("    %s: %.1f citations/year (h-index: %d)\n",
              impact_by_period$TIME_PERIOD[i],
              impact_by_period$avg_citations_per_year[i],
              impact_by_period$h_index[i]))
}

# ==============================================================================
# 9. AI/LLM Paper Impact
# ==============================================================================

cat("\n9. Comparing AI vs. non-AI paper impact...\n")

ai_impact <- M_clean %>%
  group_by(IS_AI_RELATED) %>%
  summarise(
    n = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE),
    median_citations = median(TC, na.rm = TRUE)
  ) %>%
  mutate(Category = ifelse(IS_AI_RELATED, "AI/LLM Related", "Other Topics"))

results_impact$ai_impact <- ai_impact

cat(sprintf("  • AI/LLM papers: %.1f avg citations/year\n",
            ai_impact$avg_citations_per_year[ai_impact$IS_AI_RELATED]))
cat(sprintf("  • Non-AI papers: %.1f avg citations/year\n",
            ai_impact$avg_citations_per_year[!ai_impact$IS_AI_RELATED]))

# ==============================================================================
# 10. Citation Concentration (Lorenz Curve Data)
# ==============================================================================

cat("\n10. Analyzing citation concentration...\n")

# Calculate what percentage of papers account for what percentage of citations
cumulative_citations <- M_clean %>%
  arrange(TC) %>%
  mutate(
    cumulative_docs = seq_len(n()),
    pct_docs = cumulative_docs / n() * 100,
    cumulative_citations = cumsum(TC),
    pct_citations = cumulative_citations / sum(TC) * 100
  ) %>%
  select(pct_docs, pct_citations)

results_impact$cumulative_citations <- cumulative_citations

# Top 10% of papers account for what % of citations?
top10_threshold <- quantile(M_clean$TC, 0.90, na.rm = TRUE)
top10_citations <- sum(M_clean$TC[M_clean$TC >= top10_threshold])
pct_top10 <- top10_citations / sum(M_clean$TC) * 100

cat(sprintf("  • Top 10%% of papers account for %.1f%% of citations\n",
            pct_top10))

results_impact$concentration_stats <- data.frame(
  Metric = c("Top 10% papers cite share",
             "Top 20% papers cite share",
             "Bottom 50% papers cite share"),
  Value = c(
    pct_top10,
    sum(M_clean$TC[M_clean$TC >= quantile(M_clean$TC, 0.80)]) / sum(M_clean$TC) * 100,
    sum(M_clean$TC[M_clean$TC <= quantile(M_clean$TC, 0.50)]) / sum(M_clean$TC) * 100
  )
)

# ==============================================================================
# 11. Sleeping Beauties (Late Bloomers)
# ==============================================================================

cat("\n11. Identifying potential 'sleeping beauties'...\n")

# Papers that are old but recently gaining citations
# Simple heuristic: papers >5 years old with above-average recent citation rate

sleeping_beauties <- M_clean %>%
  filter(DOC_AGE >= 5, TC_PERCENTILE >= 60) %>%
  select(SR, AU, TI, PY, TC, TC_PER_YEAR, DOC_AGE) %>%
  arrange(desc(TC_PER_YEAR)) %>%
  head(10)

results_impact$sleeping_beauties <- sleeping_beauties

cat(sprintf("  ✓ Identified %d potential 'sleeping beauties'\n",
            nrow(sleeping_beauties)))

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving impact analysis results...\n")

tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_impact, file = here(tables_dir, "impact_analysis.rds"))

# Export key tables
write.csv(top_cited,
          file = here(tables_dir, "top_cited_documents.csv"),
          row.names = FALSE)

write.csv(top_cited_normalized,
          file = here(tables_dir, "top_cited_normalized.csv"),
          row.names = FALSE)

write.csv(citation_trends,
          file = here(tables_dir, "citation_trends.csv"),
          row.names = FALSE)

write.csv(impact_by_period,
          file = here(tables_dir, "impact_by_period.csv"),
          row.names = FALSE)

write.csv(foundational,
          file = here(tables_dir, "foundational_papers.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("IMPACT & CITATION ANALYSIS COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Analyzed %d total citations\n", citation_stats$total_citations))
cat(sprintf("✓ Collection h-index: %d\n", citation_stats$h_index))
cat("\nKey findings:\n")
cat(sprintf("  • Most cited paper: %d citations\n", max(M_clean$TC)))
cat(sprintf("  • Average citations: %.1f\n", citation_stats$avg_citations))
cat(sprintf("  • Uncited papers: %.1f%%\n", citation_stats$pct_uncited))
cat(sprintf("  • Top 10%% papers account for %.1f%% of citations\n", pct_top10))
cat(sprintf("  • Foundational papers identified: %d\n", nrow(foundational)))
cat("\nNext: Run R/08_source_analysis.R\n")
cat("================================================================================\n\n")

# Clean up
rm(top_cited, top_cited_by_period, top_cited_normalized, citation_stats,
   citation_by_category, citation_trends, foundational, recent_highimpact,
   impact_by_doctype, impact_by_period, ai_impact, cumulative_citations,
   sleeping_beauties, tables_dir, top10_threshold, top10_citations, pct_top10)
if (exists("i")) rm(i)

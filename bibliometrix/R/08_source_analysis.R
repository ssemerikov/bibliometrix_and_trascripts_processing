# ==============================================================================
# Source Analysis Module
# ==============================================================================
# Purpose: Analyze journals, conferences, and publication sources
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("SOURCE ANALYSIS (Journals & Conferences)\n")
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
results_source <- list()

# ==============================================================================
# 1. Source Productivity
# ==============================================================================

cat("1. Analyzing source productivity...\n")

source_stats <- M_clean %>%
  filter(!is.na(SO) & SO != "") %>%
  group_by(SO) %>%
  summarise(
    n_documents = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    h_index = sum(sort(TC, decreasing = TRUE) >= seq_along(TC)),
    year_first = min(PY),
    year_last = max(PY),
    span = max(PY) - min(PY) + 1
  ) %>%
  arrange(desc(n_documents))

results_source$source_stats <- source_stats

top_sources <- head(source_stats, config$top_n$sources)
results_source$top_sources <- top_sources

cat(sprintf("  ✓ Analyzed %d unique sources\n", nrow(source_stats)))
cat(sprintf("  • Most productive: %s (%d documents)\n",
            source_stats$SO[1],
            source_stats$n_documents[1]))

# ==============================================================================
# 2. Source Impact
# ==============================================================================

cat("\n2. Analyzing source impact...\n")

source_impact <- source_stats %>%
  filter(n_documents >= 2) %>%  # Only sources with 2+ papers
  mutate(
    citations_per_doc = total_citations / n_documents,
    impact_category = case_when(
      h_index >= 5 ~ "High Impact",
      h_index >= 3 ~ "Medium Impact",
      TRUE ~ "Emerging"
    )
  ) %>%
  arrange(desc(total_citations))

results_source$source_impact <- source_impact

cat(sprintf("  • Most cited source: %s (%d citations)\n",
            source_impact$SO[1],
            source_impact$total_citations[1]))

# ==============================================================================
# 3. Bradford's Law Analysis
# ==============================================================================

cat("\n3. Applying Bradford's Law...\n")

# Bradford's Law: sources can be divided into 3 zones
# Core zone: few sources with many articles
# Zone 2 & 3: progressively more sources with fewer articles

total_docs <- sum(source_stats$n_documents)
target_per_zone <- total_docs / 3

# Calculate Bradford zones
source_stats_sorted <- source_stats %>%
  arrange(desc(n_documents)) %>%
  mutate(
    cumulative_docs = cumsum(n_documents),
    bradford_zone = case_when(
      cumulative_docs <= target_per_zone ~ "Core",
      cumulative_docs <= 2 * target_per_zone ~ "Zone 2",
      TRUE ~ "Zone 3"
    )
  )

bradford_summary <- source_stats_sorted %>%
  group_by(bradford_zone) %>%
  summarise(
    n_sources = n(),
    n_documents = sum(n_documents),
    pct_documents = n_documents / total_docs * 100
  )

results_source$bradford_zones <- source_stats_sorted
results_source$bradford_summary <- bradford_summary

cat("  Bradford's Law distribution:\n")
for (i in 1:nrow(bradford_summary)) {
  cat(sprintf("    %s: %d sources, %d documents (%.1f%%)\n",
              bradford_summary$bradford_zone[i],
              bradford_summary$n_sources[i],
              bradford_summary$n_documents[i],
              bradford_summary$pct_documents[i]))
}

# Core sources
core_sources <- source_stats_sorted %>%
  filter(bradford_zone == "Core")

cat(sprintf("  • Core sources: %d (publishing %.1f%% of documents)\n",
            nrow(core_sources),
            sum(core_sources$n_documents) / total_docs * 100))

# ==============================================================================
# 4. Source Dynamics Over Time
# ==============================================================================

cat("\n4. Analyzing source dynamics over time...\n")

# Top sources timeline
top_source_list <- head(source_stats$SO, 10)

source_timeline <- M_clean %>%
  filter(SO %in% top_source_list) %>%
  group_by(SO, PY) %>%
  summarise(n = n(), .groups = "drop") %>%
  arrange(SO, PY)

results_source$source_timeline <- source_timeline

cat(sprintf("  ✓ Generated timeline for top %d sources\n",
            length(top_source_list)))

# ==============================================================================
# 5. Source Type Classification
# ==============================================================================

cat("\n5. Classifying source types...\n")

# Classify sources as journals vs. conferences based on name patterns
conference_keywords <- c("conference", "proceedings", "workshop", "symposium",
                         "acm", "ieee", "international conference")

M_clean <- M_clean %>%
  mutate(
    source_type = case_when(
      grepl(paste(conference_keywords, collapse = "|"), SO, ignore.case = TRUE) ~ "Conference",
      !is.na(SO) & SO != "" ~ "Journal",
      TRUE ~ "Unknown"
    )
  )

source_type_stats <- M_clean %>%
  group_by(source_type) %>%
  summarise(
    n_documents = n(),
    pct = n() / nrow(M_clean) * 100,
    avg_citations = mean(TC, na.rm = TRUE),
    total_citations = sum(TC, na.rm = TRUE)
  ) %>%
  arrange(desc(n_documents))

results_source$source_type_stats <- source_type_stats

cat("  Source type distribution:\n")
for (i in 1:nrow(source_type_stats)) {
  cat(sprintf("    %s: %d docs (%.1f%%), avg %.1f citations\n",
              source_type_stats$source_type[i],
              source_type_stats$n_documents[i],
              source_type_stats$pct[i],
              source_type_stats$avg_citations[i]))
}

# ==============================================================================
# 6. Source Growth Analysis
# ==============================================================================

cat("\n6. Analyzing source growth patterns...\n")

# New sources entering the field over time
sources_by_entry_year <- M_clean %>%
  filter(!is.na(SO) & SO != "") %>%
  group_by(SO) %>%
  summarise(first_year = min(PY)) %>%
  group_by(first_year) %>%
  summarise(new_sources = n()) %>%
  arrange(first_year) %>%
  mutate(cumulative_sources = cumsum(new_sources))

results_source$sources_by_entry_year <- sources_by_entry_year

cat("  ✓ Tracked source entry patterns over time\n")

# ==============================================================================
# 7. Source Concentration
# ==============================================================================

cat("\n7. Analyzing source concentration...\n")

# What percentage of sources account for what percentage of documents?
concentration_stats <- source_stats %>%
  summarise(
    total_sources = n(),
    # Top 5 sources
    top5_docs = sum(head(n_documents, 5)),
    top5_pct = sum(head(n_documents, 5)) / total_docs * 100,
    # Top 10 sources
    top10_docs = sum(head(n_documents, 10)),
    top10_pct = sum(head(n_documents, 10)) / total_docs * 100,
    # Top 20% sources
    top20pct_sources = ceiling(n() * 0.20),
    top20pct_docs = sum(head(n_documents, ceiling(n() * 0.20))),
    top20pct_docs_pct = sum(head(n_documents, ceiling(n() * 0.20))) / total_docs * 100
  )

results_source$concentration_stats <- concentration_stats

cat(sprintf("  • Top 5 sources: %.1f%% of documents\n",
            concentration_stats$top5_pct))
cat(sprintf("  • Top 10 sources: %.1f%% of documents\n",
            concentration_stats$top10_pct))

# ==============================================================================
# 8. Most Influential Sources
# ==============================================================================

cat("\n8. Identifying most influential sources...\n")

# Combine productivity and impact
influential_sources <- source_stats %>%
  filter(n_documents >= 2) %>%
  mutate(
    influence_score = (n_documents / max(n_documents) * 0.4) +
                      (total_citations / max(total_citations) * 0.4) +
                      (h_index / max(h_index) * 0.2)
  ) %>%
  arrange(desc(influence_score)) %>%
  head(15)

results_source$influential_sources <- influential_sources

cat(sprintf("  ✓ Ranked top %d influential sources\n",
            nrow(influential_sources)))

# ==============================================================================
# 9. Source Specialization
# ==============================================================================

cat("\n9. Analyzing source specialization...\n")

# For top sources, identify their topic focus
source_topics <- data.frame()

for (src in head(source_stats$SO, 10)) {
  src_docs <- M_clean %>% filter(SO == src)

  # Extract keywords from these documents
  src_keywords <- c(
    unlist(strsplit(src_docs$DE, ";")),
    unlist(strsplit(src_docs$ID, ";"))
  )
  src_keywords <- trimws(src_keywords)
  src_keywords <- src_keywords[src_keywords != "" & !is.na(src_keywords)]

  if (length(src_keywords) > 0) {
    top_kw <- head(names(sort(table(src_keywords), decreasing = TRUE)), 5)

    source_topics <- rbind(source_topics, data.frame(
      Source = src,
      n_documents = nrow(src_docs),
      top_keywords = paste(top_kw, collapse = "; ")
    ))
  }
}

results_source$source_topics <- source_topics

cat(sprintf("  ✓ Identified topic specialization for %d sources\n",
            nrow(source_topics)))

# ==============================================================================
# 10. Open Access Analysis
# ==============================================================================

cat("\n10. Analyzing open access patterns...\n")

if ("OA" %in% colnames(M_clean)) {
  oa_stats <- M_clean %>%
    group_by(OA) %>%
    summarise(
      n = n(),
      pct = n() / nrow(M_clean) * 100
    )

  results_source$oa_stats <- oa_stats

  cat("  Open access distribution:\n")
  for (i in 1:nrow(oa_stats)) {
    cat(sprintf("    %s: %d docs (%.1f%%)\n",
                oa_stats$OA[i],
                oa_stats$n[i],
                oa_stats$pct[i]))
  }
} else {
  cat("  ⚠ Open access information not available\n")
  results_source$oa_stats <- NULL
}

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving source analysis results...\n")

tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_source, file = here(tables_dir, "source_analysis.rds"))

# Export key tables
write.csv(top_sources,
          file = here(tables_dir, "top_sources.csv"),
          row.names = FALSE)

write.csv(bradford_summary,
          file = here(tables_dir, "bradford_zones.csv"),
          row.names = FALSE)

write.csv(source_type_stats,
          file = here(tables_dir, "source_types.csv"),
          row.names = FALSE)

write.csv(influential_sources,
          file = here(tables_dir, "influential_sources.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("SOURCE ANALYSIS COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Analyzed %d unique sources\n", nrow(source_stats)))
cat("\nKey findings:\n")
cat(sprintf("  • Most productive source: %s (%d documents)\n",
            source_stats$SO[1],
            source_stats$n_documents[1]))
cat(sprintf("  • Core sources (Bradford): %d\n", nrow(core_sources)))
cat(sprintf("  • Conference papers: %.1f%%\n",
            source_type_stats$pct[source_type_stats$source_type == "Conference"]))
cat(sprintf("  • Top 10 sources: %.1f%% of documents\n",
            concentration_stats$top10_pct))
cat("\nNext: Run R/09_network_analysis.R (CRITICAL)\n")
cat("================================================================================\n\n")

# Clean up
rm(source_stats, top_sources, source_impact, total_docs, target_per_zone,
   source_stats_sorted, bradford_summary, core_sources, top_source_list,
   source_timeline, conference_keywords, source_type_stats,
   sources_by_entry_year, concentration_stats, influential_sources,
   source_topics, tables_dir)
if (exists("oa_stats")) rm(oa_stats)
if (exists("src")) rm(src)
if (exists("i")) rm(i)

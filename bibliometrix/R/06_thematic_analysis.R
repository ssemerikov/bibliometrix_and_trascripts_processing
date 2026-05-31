# ==============================================================================
# Thematic Analysis Module (CRITICAL)
# ==============================================================================
# Purpose: Analyze keywords, topics, and thematic evolution including AI/LLM trends
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("THEMATIC ANALYSIS (CRITICAL MODULE)\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(FactoMineR)
  library(factoextra)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))

# Create results list
results_thematic <- list()

# ==============================================================================
# 1. Keyword Frequency Analysis
# ==============================================================================

cat("1. Analyzing keyword frequencies...\n")

# Extract author keywords (DE)
author_keywords <- unlist(strsplit(M_clean$DE, ";"))
author_keywords <- trimws(author_keywords)
author_keywords <- author_keywords[author_keywords != "" & !is.na(author_keywords)]

# Extract index keywords (ID - Keywords Plus)
index_keywords <- unlist(strsplit(M_clean$ID, ";"))
index_keywords <- trimws(index_keywords)
index_keywords <- index_keywords[index_keywords != "" & !is.na(index_keywords)]

# Author keywords frequency
de_freq <- as.data.frame(table(author_keywords))
colnames(de_freq) <- c("Keyword", "Frequency")
de_freq <- de_freq %>%
  arrange(desc(Frequency)) %>%
  mutate(
    pct = Frequency / nrow(M_clean) * 100,
    Type = "Author Keywords"
  )

# Index keywords frequency
id_freq <- as.data.frame(table(index_keywords))
colnames(id_freq) <- c("Keyword", "Frequency")
id_freq <- id_freq %>%
  arrange(desc(Frequency)) %>%
  mutate(
    pct = Frequency / nrow(M_clean) * 100,
    Type = "Index Keywords"
  )

results_thematic$keyword_freq_de <- head(de_freq, config$top_n$keywords)
results_thematic$keyword_freq_id <- head(id_freq, config$top_n$keywords)

cat(sprintf("  ✓ Analyzed %d unique author keywords\n", nrow(de_freq)))
cat(sprintf("  ✓ Analyzed %d unique index keywords\n", nrow(id_freq)))
cat(sprintf("  • Most frequent author keyword: %s (%d occurrences)\n",
            de_freq$Keyword[1], de_freq$Frequency[1]))

# ==============================================================================
# 2. AI/LLM Keyword Trends Over Time
# ==============================================================================

cat("\n2. Analyzing AI/LLM keyword trends...\n")

# For each AI keyword, track frequency over time
ai_keyword_trends <- data.frame()

for (kw in config$ai_keywords[1:15]) {  # Analyze top AI keywords
  # Count by year
  yearly_count <- M_clean %>%
    mutate(
      has_keyword = grepl(kw, paste(DE, ID, TI, AB), ignore.case = TRUE)
    ) %>%
    group_by(PY) %>%
    summarise(
      n_docs = sum(has_keyword),
      pct = sum(has_keyword) / n() * 100
    ) %>%
    mutate(Keyword = kw)

  ai_keyword_trends <- rbind(ai_keyword_trends, yearly_count)
}

results_thematic$ai_keyword_trends <- ai_keyword_trends

# Keyword emergence by period
ai_by_period <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  summarise(
    total_docs = n(),
    ai_related = sum(IS_AI_RELATED),
    pct_ai = sum(IS_AI_RELATED) / n() * 100
  )

results_thematic$ai_by_period <- ai_by_period

cat("  ✓ Analyzed AI/LLM keyword trends across time periods\n")
cat("  AI/LLM prevalence by period:\n")
for (i in 1:nrow(ai_by_period)) {
  cat(sprintf("    %s: %.1f%%\n",
              ai_by_period$TIME_PERIOD[i],
              ai_by_period$pct_ai[i]))
}

# ==============================================================================
# 3. Emerging vs. Traditional Topics
# ==============================================================================

cat("\n3. Identifying emerging vs. traditional topics...\n")

# Compare keyword usage in AI Era vs. Traditional period
traditional_docs <- M_clean %>% filter(TIME_PERIOD == "Traditional")
ai_era_docs <- M_clean %>% filter(TIME_PERIOD == "AI Era")

# Traditional keywords
trad_kw <- unlist(c(
  strsplit(traditional_docs$DE, ";"),
  strsplit(traditional_docs$ID, ";")
))
trad_kw <- table(trimws(trad_kw))

# AI era keywords
ai_kw <- unlist(c(
  strsplit(ai_era_docs$DE, ";"),
  strsplit(ai_era_docs$ID, ";")
))
ai_kw <- table(trimws(ai_kw))

# Find keywords that are much more common in AI era
keyword_comparison <- data.frame(
  Keyword = unique(c(names(trad_kw), names(ai_kw))),
  Traditional_freq = 0,
  AI_era_freq = 0
)

keyword_comparison$Traditional_freq <- sapply(keyword_comparison$Keyword, function(k) {
  ifelse(k %in% names(trad_kw), as.numeric(trad_kw[k]), 0)
})

keyword_comparison$AI_era_freq <- sapply(keyword_comparison$Keyword, function(k) {
  ifelse(k %in% names(ai_kw), as.numeric(ai_kw[k]), 0)
})

keyword_comparison <- keyword_comparison %>%
  filter(Keyword != "" & !is.na(Keyword)) %>%
  mutate(
    Traditional_pct = Traditional_freq / nrow(traditional_docs) * 100,
    AI_era_pct = AI_era_freq / nrow(ai_era_docs) * 100,
    Growth = AI_era_pct - Traditional_pct,
    Category = case_when(
      Growth > 5 & AI_era_freq >= 3 ~ "Emerging",
      Traditional_pct > 5 & Growth < -2 ~ "Declining",
      TRUE ~ "Stable"
    )
  ) %>%
  arrange(desc(Growth))

# Top emerging topics
emerging_topics <- keyword_comparison %>%
  filter(Category == "Emerging") %>%
  head(20)

# Traditional/declining topics
declining_topics <- keyword_comparison %>%
  filter(Category == "Declining") %>%
  head(10)

results_thematic$emerging_topics <- emerging_topics
results_thematic$declining_topics <- declining_topics
results_thematic$keyword_comparison <- keyword_comparison

cat(sprintf("  ✓ Identified %d emerging topics\n", nrow(emerging_topics)))
cat(sprintf("  ✓ Identified %d declining topics\n", nrow(declining_topics)))
if (nrow(emerging_topics) > 0) {
  cat(sprintf("  • Top emerging topic: %s (+%.1f%%)\n",
              emerging_topics$Keyword[1],
              emerging_topics$Growth[1]))
}

# ==============================================================================
# 4. Keyword Co-occurrence Analysis
# ==============================================================================

cat("\n4. Analyzing keyword co-occurrence patterns...\n")

# Use bibliometrix's built-in co-occurrence network
# Create keyword co-occurrence matrix for author keywords
if (nrow(de_freq) >= config$thematic$min_freq) {
  # Get keywords that appear at least min_freq times
  frequent_keywords <- de_freq$Keyword[de_freq$Frequency >= config$thematic$min_freq]

  cat(sprintf("  • Analyzing co-occurrence of %d frequent keywords\n",
              length(frequent_keywords)))

  # bibliometrix will handle this in network analysis (R/09)
  # For now, just note the setup
  results_thematic$frequent_keywords <- frequent_keywords
  cat("  ✓ Prepared data for co-word network analysis\n")
} else {
  cat("  ⚠ Insufficient keywords for co-occurrence analysis\n")
  results_thematic$frequent_keywords <- NULL
}

# ==============================================================================
# 5. Thematic Map Preparation
# ==============================================================================

cat("\n5. Preparing data for thematic mapping...\n")

# bibliometrix's thematicMap requires specific data structure
# We'll prepare the data here for visualization later

# Combine all keywords
all_keywords <- c(author_keywords, index_keywords)
all_keywords <- all_keywords[all_keywords != "" & !is.na(all_keywords)]

# Create document-keyword matrix for top keywords
top_kw_list <- head(de_freq$Keyword, config$thematic$n_keywords)

results_thematic$top_keywords_for_mapping <- top_kw_list
cat(sprintf("  ✓ Prepared %d keywords for thematic mapping\n",
            length(top_kw_list)))

# ==============================================================================
# 6. Conceptual Structure Analysis (MCA)
# ==============================================================================

cat("\n6. Performing conceptual structure analysis...\n")

# Multiple Correspondence Analysis on keywords
# Create a simple document-term matrix

# Get top keywords
mca_keywords <- head(de_freq$Keyword, min(50, nrow(de_freq)))

# Create binary matrix: document x keyword
doc_kw_matrix <- matrix(0,
                        nrow = nrow(M_clean),
                        ncol = length(mca_keywords))
colnames(doc_kw_matrix) <- mca_keywords
rownames(doc_kw_matrix) <- M_clean$SR

for (i in 1:nrow(M_clean)) {
  doc_keywords <- unlist(strsplit(M_clean$DE[i], ";"))
  doc_keywords <- trimws(doc_keywords)

  for (kw in doc_keywords) {
    if (kw %in% mca_keywords) {
      doc_kw_matrix[i, kw] <- 1
    }
  }
}

# Only perform MCA if we have enough variation
if (ncol(doc_kw_matrix) >= 5 && sum(doc_kw_matrix) > 0) {
  # Remove columns with no variation
  col_sums <- colSums(doc_kw_matrix)
  doc_kw_matrix <- doc_kw_matrix[, col_sums > 0 & col_sums < nrow(doc_kw_matrix)]

  if (ncol(doc_kw_matrix) >= 5) {
    tryCatch({
      # Perform MCA
      mca_result <- MCA(doc_kw_matrix,
                        ncp = min(5, ncol(doc_kw_matrix) - 1),
                        graph = FALSE)

      results_thematic$mca_result <- mca_result

      # Get coordinates for visualization
      mca_coords <- as.data.frame(mca_result$var$coord[, 1:2])
      mca_coords$Keyword <- rownames(mca_coords)
      results_thematic$mca_coords <- mca_coords

      cat("  ✓ MCA analysis completed\n")
      cat(sprintf("  • Analyzed %d keywords in conceptual space\n",
                  nrow(mca_coords)))
    }, error = function(e) {
      cat("  ⚠ MCA analysis failed:", e$message, "\n")
      results_thematic$mca_result <- NULL
    })
  } else {
    cat("  ⚠ Insufficient keyword variation for MCA\n")
    results_thematic$mca_result <- NULL
  }
} else {
  cat("  ⚠ Insufficient data for conceptual structure analysis\n")
  results_thematic$mca_result <- NULL
}

# ==============================================================================
# 7. Topic Clustering
# ==============================================================================

cat("\n7. Performing topic clustering...\n")

# Group keywords into conceptual clusters based on co-occurrence
# Simplified version - full clustering will be in network analysis

keyword_groups <- list(
  "AI_ML" = c("artificial intelligence", "machine learning", "deep learning",
              "neural network", "llm", "gpt", "chatgpt"),
  "Assessment" = c("automated assessment", "automated grading", "automated feedback",
                   "assessment", "evaluation", "grading"),
  "Programming" = c("programming", "coding", "code", "software", "algorithm"),
  "Education" = c("education", "learning", "teaching", "student", "course"),
  "Generation" = c("code generation", "program synthesis", "automatic generation")
)

# Count documents in each topic cluster
topic_counts <- data.frame(
  Topic = names(keyword_groups),
  n_documents = 0,
  pct = 0
)

for (i in 1:length(keyword_groups)) {
  topic_name <- names(keyword_groups)[i]
  topic_keywords <- keyword_groups[[i]]

  # Count documents containing any of these keywords
  pattern <- paste(topic_keywords, collapse = "|")

  n_docs <- sum(grepl(pattern,
                      paste(M_clean$DE, M_clean$ID, M_clean$TI),
                      ignore.case = TRUE))

  topic_counts$n_documents[i] <- n_docs
  topic_counts$pct[i] <- n_docs / nrow(M_clean) * 100
}

topic_counts <- topic_counts %>% arrange(desc(n_documents))
results_thematic$topic_counts <- topic_counts

cat("  Topic distribution:\n")
for (i in 1:nrow(topic_counts)) {
  cat(sprintf("    %s: %d documents (%.1f%%)\n",
              topic_counts$Topic[i],
              topic_counts$n_documents[i],
              topic_counts$pct[i]))
}

# ==============================================================================
# 8. Keyword Growth Analysis
# ==============================================================================

cat("\n8. Analyzing keyword growth rates...\n")

# For top keywords, calculate growth rate over time
top_kw_for_growth <- head(de_freq$Keyword, 20)

keyword_growth <- data.frame()

for (kw in top_kw_for_growth) {
  # Count by year
  kw_by_year <- M_clean %>%
    mutate(has_kw = grepl(kw, DE, fixed = TRUE)) %>%
    group_by(PY) %>%
    summarise(
      n = sum(has_kw),
      total = n()
    ) %>%
    mutate(
      pct = n / total * 100,
      Keyword = kw
    )

  keyword_growth <- rbind(keyword_growth, kw_by_year)
}

results_thematic$keyword_growth <- keyword_growth

cat(sprintf("  ✓ Analyzed growth patterns for %d top keywords\n",
            length(top_kw_for_growth)))

# ==============================================================================
# 9. Abstract Topic Analysis
# ==============================================================================

cat("\n9. Analyzing topics in abstracts...\n")

# Extract most common meaningful words from abstracts
# (excluding stopwords)
common_stopwords <- c("the", "a", "an", "and", "or", "but", "in", "on",
                      "at", "to", "for", "of", "with", "by", "from", "this",
                      "that", "these", "those", "is", "are", "was", "were",
                      "be", "been", "being", "have", "has", "had", "do",
                      "does", "did", "will", "would", "could", "should",
                      "may", "might", "can", "must", "use", "used", "using")

# Extract words from abstracts
all_abstract_words <- tolower(unlist(strsplit(M_clean$AB, "\\W+")))
all_abstract_words <- all_abstract_words[!all_abstract_words %in% common_stopwords]
all_abstract_words <- all_abstract_words[nchar(all_abstract_words) > 3]

abstract_word_freq <- as.data.frame(table(all_abstract_words))
colnames(abstract_word_freq) <- c("Word", "Frequency")
abstract_word_freq <- abstract_word_freq %>%
  arrange(desc(Frequency)) %>%
  head(50)

results_thematic$abstract_words <- abstract_word_freq

cat(sprintf("  ✓ Extracted %d frequent terms from abstracts\n",
            nrow(abstract_word_freq)))

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving thematic analysis results...\n")

tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_thematic, file = here(tables_dir, "thematic_analysis.rds"))

# Export key tables
write.csv(results_thematic$keyword_freq_de,
          file = here(tables_dir, "author_keywords_frequency.csv"),
          row.names = FALSE)

write.csv(results_thematic$keyword_freq_id,
          file = here(tables_dir, "index_keywords_frequency.csv"),
          row.names = FALSE)

write.csv(results_thematic$emerging_topics,
          file = here(tables_dir, "emerging_topics.csv"),
          row.names = FALSE)

write.csv(results_thematic$ai_by_period,
          file = here(tables_dir, "ai_prevalence_by_period.csv"),
          row.names = FALSE)

write.csv(topic_counts,
          file = here(tables_dir, "topic_clusters.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("THEMATIC ANALYSIS COMPLETE (CRITICAL MODULE)\n")
cat("================================================================================\n")
cat(sprintf("✓ Analyzed %d unique author keywords\n", nrow(de_freq)))
cat(sprintf("✓ Analyzed %d unique index keywords\n", nrow(id_freq)))
cat(sprintf("✓ Identified %d emerging topics\n", nrow(emerging_topics)))
cat("\nKey findings:\n")
cat(sprintf("  • Most frequent keyword: %s\n", de_freq$Keyword[1]))
if (nrow(emerging_topics) > 0) {
  cat(sprintf("  • Top emerging topic: %s\n", emerging_topics$Keyword[1]))
}
cat(sprintf("  • AI/LLM prevalence in AI Era: %.1f%%\n",
            ai_by_period$pct_ai[ai_by_period$TIME_PERIOD == "AI Era"]))
cat(sprintf("  • Identified %d topic clusters\n", nrow(topic_counts)))
cat("\nNext: Run R/07_impact_analysis.R\n")
cat("================================================================================\n\n")

# Clean up
rm(author_keywords, index_keywords, de_freq, id_freq, ai_keyword_trends,
   ai_by_period, traditional_docs, ai_era_docs, trad_kw, ai_kw,
   keyword_comparison, emerging_topics, declining_topics, all_keywords,
   top_kw_list, mca_keywords, doc_kw_matrix, topic_counts, keyword_groups,
   top_kw_for_growth, keyword_growth, common_stopwords, all_abstract_words,
   abstract_word_freq, tables_dir)
if (exists("i")) rm(i)
if (exists("kw")) rm(kw)
if (exists("mca_result")) rm(mca_result)
if (exists("mca_coords")) rm(mca_coords)
if (exists("col_sums")) rm(col_sums)

# ==============================================================================
# Author Analysis Module
# ==============================================================================
# Purpose: Analyze author productivity, impact, and collaboration patterns
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("AUTHOR ANALYSIS\n")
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
results_author <- list()

# ==============================================================================
# 1. Author Productivity
# ==============================================================================

cat("1. Analyzing author productivity...\n")

# Extract all authors and count documents
all_authors <- unlist(strsplit(M_clean$AU, ";"))
all_authors <- trimws(all_authors)
all_authors <- all_authors[all_authors != "" & !is.na(all_authors)]

author_productivity <- as.data.frame(table(all_authors))
colnames(author_productivity) <- c("Author", "n_documents")
author_productivity <- author_productivity %>%
  arrange(desc(n_documents))

# Add percentage
author_productivity <- author_productivity %>%
  mutate(pct = n_documents / nrow(M_clean) * 100)

results_author$author_productivity <- author_productivity

cat(sprintf("  ✓ Analyzed %d unique authors\n", nrow(author_productivity)))
cat(sprintf("  • Most productive: %s (%d documents)\n",
            author_productivity$Author[1],
            author_productivity$n_documents[1]))

# Top N authors
top_authors <- head(author_productivity, config$top_n$authors)
results_author$top_authors <- top_authors

# ==============================================================================
# 2. Author Citations
# ==============================================================================

cat("\n2. Calculating author citation metrics...\n")

# For each author, calculate total citations from their documents
author_citations <- data.frame(
  Author = character(),
  n_documents = integer(),
  total_citations = integer(),
  avg_citations = numeric(),
  h_index = integer(),
  stringsAsFactors = FALSE
)

# Get unique authors from top authors list (more efficient)
top_author_list <- head(author_productivity$Author, config$top_n$authors_extended)

for (author in top_author_list) {
  # Find documents by this author
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]

  if (nrow(author_docs) > 0) {
    # Calculate metrics
    n_docs <- nrow(author_docs)
    total_cit <- sum(author_docs$TC, na.rm = TRUE)
    avg_cit <- mean(author_docs$TC, na.rm = TRUE)

    # Calculate h-index
    citations_sorted <- sort(author_docs$TC, decreasing = TRUE)
    h_idx <- sum(citations_sorted >= seq_along(citations_sorted))

    author_citations <- rbind(author_citations, data.frame(
      Author = author,
      n_documents = n_docs,
      total_citations = total_cit,
      avg_citations = avg_cit,
      h_index = h_idx
    ))
  }
}

# Sort by total citations
author_citations <- author_citations %>%
  arrange(desc(total_citations))

results_author$author_citations <- author_citations

cat(sprintf("  ✓ Calculated citations for %d top authors\n", nrow(author_citations)))
cat(sprintf("  • Most cited: %s (%d total citations, h-index: %d)\n",
            author_citations$Author[1],
            author_citations$total_citations[1],
            author_citations$h_index[1]))

# ==============================================================================
# 3. Lotka's Law Analysis
# ==============================================================================

cat("\n3. Applying Lotka's Law...\n")

# Lotka's Law: distribution of author productivity
# Predicts that the number of authors making n contributions is about 1/n² of those making 1 contribution

productivity_dist <- author_productivity %>%
  group_by(n_documents) %>%
  summarise(n_authors = n()) %>%
  mutate(
    pct_authors = n_authors / sum(n_authors) * 100,
    # Theoretical Lotka distribution (simplified)
    lotka_expected = (n_authors[1] / (n_documents^2))
  )

results_author$productivity_dist <- productivity_dist

cat("  Productivity distribution:\n")
for (i in 1:min(5, nrow(productivity_dist))) {
  cat(sprintf("    %d document(s): %d authors (%.1f%%)\n",
              productivity_dist$n_documents[i],
              productivity_dist$n_authors[i],
              productivity_dist$pct_authors[i]))
}

# Percentage of one-time authors
one_time_pct <- productivity_dist$pct_authors[productivity_dist$n_documents == 1]
cat(sprintf("  • One-time authors: %.1f%% (Lotka's Law predicts ~60%%)\n", one_time_pct))

# ==============================================================================
# 4. Author Productivity Over Time
# ==============================================================================

cat("\n4. Analyzing author productivity over time...\n")

# Find productive authors and track their publication years
productive_authors <- head(author_productivity$Author, 10)

author_timeline <- data.frame()

for (author in productive_authors) {
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]
  author_years <- author_docs %>%
    group_by(PY) %>%
    summarise(n = n()) %>%
    mutate(Author = author)
  author_timeline <- rbind(author_timeline, author_years)
}

results_author$author_timeline <- author_timeline

cat(sprintf("  ✓ Generated timeline for top %d authors\n", length(productive_authors)))

# ==============================================================================
# 5. Author Impact by Time Period
# ==============================================================================

cat("\n5. Analyzing author impact by time period...\n")

author_by_period <- data.frame()

for (author in top_author_list[1:20]) {
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]

  period_stats <- author_docs %>%
    group_by(TIME_PERIOD) %>%
    summarise(
      n_documents = n(),
      avg_citations_per_year = mean(TC_PER_YEAR, na.rm = TRUE)
    ) %>%
    mutate(Author = author)

  author_by_period <- rbind(author_by_period, period_stats)
}

results_author$author_by_period <- author_by_period

cat("  ✓ Analyzed author productivity across time periods\n")

# ==============================================================================
# 6. Collaboration Index
# ==============================================================================

cat("\n6. Calculating collaboration metrics...\n")

# For top authors, calculate their collaboration patterns
author_collab <- data.frame()

for (author in top_author_list[1:20]) {
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]

  collab_stats <- data.frame(
    Author = author,
    n_documents = nrow(author_docs),
    single_authored = sum(author_docs$n_authors == 1),
    multi_authored = sum(author_docs$n_authors > 1),
    avg_coauthors = mean(author_docs$n_authors - 1, na.rm = TRUE), # Subtract self
    max_coauthors = max(author_docs$n_authors - 1, na.rm = TRUE)
  )

  author_collab <- rbind(author_collab, collab_stats)
}

author_collab <- author_collab %>%
  mutate(collaboration_index = multi_authored / n_documents * 100) %>%
  arrange(desc(collaboration_index))

results_author$author_collab <- author_collab

cat("  ✓ Calculated collaboration metrics for top authors\n")
cat(sprintf("  • Average co-authors per document: %.1f\n",
            mean(author_collab$avg_coauthors)))

# ==============================================================================
# 7. Author Dominance Factor
# ==============================================================================

cat("\n7. Calculating author dominance...\n")

# Dominance factor = fraction of multi-authored papers where author is first author
author_dominance <- data.frame()

for (author in top_author_list[1:20]) {
  # Get first authors for each document
  first_authors <- sapply(strsplit(M_clean$AU, ";"), function(x) trimws(x[1]))

  # Documents by this author
  author_docs_idx <- grepl(author, M_clean$AU, fixed = TRUE)
  author_multi <- author_docs_idx & M_clean$n_authors > 1

  if (sum(author_multi) > 0) {
    first_author_count <- sum(first_authors[author_multi] == author)
    dominance <- first_author_count / sum(author_multi) * 100

    author_dominance <- rbind(author_dominance, data.frame(
      Author = author,
      multi_authored_papers = sum(author_multi),
      first_author_papers = first_author_count,
      dominance_factor = dominance
    ))
  }
}

author_dominance <- author_dominance %>%
  arrange(desc(dominance_factor))

results_author$author_dominance <- author_dominance

cat("  ✓ Calculated dominance factors for top authors\n")

# ==============================================================================
# 8. Author Keyword Specialization
# ==============================================================================

cat("\n8. Analyzing author keyword specialization...\n")

# For top authors, find their most common keywords
author_keywords <- list()

for (author in top_author_list[1:10]) {
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]

  # Extract all keywords from this author's documents
  all_kw <- c(
    unlist(strsplit(author_docs$DE, ";")),
    unlist(strsplit(author_docs$ID, ";"))
  )
  all_kw <- trimws(all_kw)
  all_kw <- all_kw[all_kw != "" & !is.na(all_kw)]

  if (length(all_kw) > 0) {
    kw_freq <- as.data.frame(table(all_kw))
    colnames(kw_freq) <- c("Keyword", "Frequency")
    kw_freq <- kw_freq %>%
      arrange(desc(Frequency)) %>%
      head(5)

    author_keywords[[author]] <- kw_freq
  }
}

results_author$author_keywords <- author_keywords

cat(sprintf("  ✓ Identified keyword specializations for %d authors\n",
            length(author_keywords)))

# ==============================================================================
# 9. Emerging vs. Established Authors
# ==============================================================================

cat("\n9. Identifying emerging vs. established authors...\n")

# Emerging: first publication in last 5 years
# Established: first publication >5 years ago

author_classification <- data.frame()

for (author in top_author_list[1:20]) {
  author_docs <- M_clean[grepl(author, M_clean$AU, fixed = TRUE), ]

  first_year <- min(author_docs$PY)
  last_year <- max(author_docs$PY)
  career_span <- last_year - first_year + 1
  current_year <- max(M_clean$PY)

  classification <- ifelse(first_year >= current_year - 5, "Emerging", "Established")

  author_classification <- rbind(author_classification, data.frame(
    Author = author,
    first_year = first_year,
    last_year = last_year,
    career_span = career_span,
    n_documents = nrow(author_docs),
    classification = classification
  ))
}

author_classification <- author_classification %>%
  arrange(desc(n_documents))

results_author$author_classification <- author_classification

emerging_count <- sum(author_classification$classification == "Emerging")
established_count <- sum(author_classification$classification == "Established")

cat(sprintf("  • Emerging authors: %d\n", emerging_count))
cat(sprintf("  • Established authors: %d\n", established_count))

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving author analysis results...\n")

tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_author, file = here(tables_dir, "author_analysis.rds"))

# Export key tables
write.csv(top_authors,
          file = here(tables_dir, "top_authors_productivity.csv"),
          row.names = FALSE)

write.csv(author_citations,
          file = here(tables_dir, "author_citations.csv"),
          row.names = FALSE)

write.csv(productivity_dist,
          file = here(tables_dir, "lotka_distribution.csv"),
          row.names = FALSE)

write.csv(author_collab,
          file = here(tables_dir, "author_collaboration.csv"),
          row.names = FALSE)

write.csv(author_classification,
          file = here(tables_dir, "author_classification.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("AUTHOR ANALYSIS COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Analyzed %d unique authors\n", nrow(author_productivity)))
cat(sprintf("✓ Generated 9 types of author metrics\n"))
cat("\nKey findings:\n")
cat(sprintf("  • Most productive author: %s (%d documents)\n",
            author_productivity$Author[1],
            author_productivity$n_documents[1]))
cat(sprintf("  • Most cited author: %s (%d citations)\n",
            author_citations$Author[1],
            author_citations$total_citations[1]))
cat(sprintf("  • One-time authors: %.1f%%\n", one_time_pct))
cat(sprintf("  • Average collaboration index: %.1f%%\n",
            mean(author_collab$collaboration_index)))
cat(sprintf("  • Emerging authors in top 20: %d\n", emerging_count))
cat("\nNext: Run R/05_institution_analysis.R\n")
cat("================================================================================\n\n")

# Clean up
rm(all_authors, author_productivity, top_authors, author_citations,
   productivity_dist, author_timeline, author_by_period, author_collab,
   author_dominance, author_keywords, author_classification,
   tables_dir, top_author_list, productive_authors,
   one_time_pct, emerging_count, established_count)
if (exists("author")) rm(author)
if (exists("i")) rm(i)
if (exists("author_docs")) rm(author_docs)

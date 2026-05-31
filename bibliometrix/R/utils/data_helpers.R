# ==============================================================================
# Data Helper Functions
# ==============================================================================
# Purpose: Utility functions for data manipulation and processing
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

library(dplyr)
library(stringr)
library(tidyr)

# ==============================================================================
# Data Validation Functions
# ==============================================================================

# Validate bibliometric data
validate_biblio_data <- function(M, expected_docs = 105, year_min = 2008, year_max = 2025) {
  cat("Validating bibliometric data...\n")

  checks <- list()

  # Check document count
  actual_docs <- nrow(M)
  checks$doc_count <- actual_docs == expected_docs
  cat(sprintf("  Documents: %d (expected: %d) %s\n",
             actual_docs, expected_docs,
             ifelse(checks$doc_count, "✓", "⚠")))

  # Check year range
  year_range_ok <- all(M$PY >= year_min & M$PY <= year_max, na.rm = TRUE)
  checks$year_range <- year_range_ok
  cat(sprintf("  Year range: %d-%d %s\n",
             min(M$PY, na.rm = TRUE), max(M$PY, na.rm = TRUE),
             ifelse(year_range_ok, "✓", "⚠")))

  # Check required fields
  required_fields <- c("AU", "TI", "PY", "SO")
  missing_fields <- required_fields[!required_fields %in% names(M)]

  if (length(missing_fields) == 0) {
    checks$required_fields <- TRUE
    cat("  Required fields: All present ✓\n")
  } else {
    checks$required_fields <- FALSE
    cat(sprintf("  Required fields: Missing %s ⚠\n", paste(missing_fields, collapse = ", ")))
  }

  # Summary
  all_passed <- all(unlist(checks))
  if (all_passed) {
    cat("\n✓ All validation checks passed!\n")
  } else {
    cat("\n⚠ Some validation checks failed. Please review.\n")
  }

  return(checks)
}

# ==============================================================================
# Text Processing Functions
# ==============================================================================

# Clean and normalize keywords
clean_keywords <- function(keywords_vector) {
  keywords_vector %>%
    str_to_lower() %>%
    str_trim() %>%
    str_squish()
}

# Extract AI-related keywords
filter_ai_keywords <- function(M, ai_keywords) {
  M %>%
    mutate(
      has_ai = str_detect(str_to_lower(paste(DE, ID, AB, sep = " ")),
                         paste(ai_keywords, collapse = "|"))
    )
}

# Split multi-value field
split_field <- function(field_vector, sep = ";") {
  field_vector %>%
    str_split(sep) %>%
    lapply(str_trim) %>%
    lapply(function(x) x[x != ""])
}

# ==============================================================================
# Data Enrichment Functions
# ==============================================================================

# Calculate normalized citations
add_normalized_citations <- function(M, current_year = 2025) {
  M %>%
    mutate(
      document_age = current_year - PY + 1,
      TC_per_year = TC / document_age,
      TC_normalized = TC / mean(TC, na.rm = TRUE)
    )
}

# Classify time periods
classify_time_period <- function(M, traditional_end = 2020, transition_end = 2022) {
  M %>%
    mutate(
      period = case_when(
        PY <= traditional_end ~ "traditional",
        PY <= transition_end ~ "transition",
        TRUE ~ "ai_era"
      ),
      period_label = case_when(
        period == "traditional" ~ "Традиційний (2008-2020)",
        period == "transition" ~ "Перехідний (2021-2022)",
        period == "ai_era" ~ "Ера AI/LLM (2023-2025)"
      )
    )
}

# ==============================================================================
# Aggregation Functions
# ==============================================================================

# Create top-N table
create_top_n_table <- function(data, value_col, name_col = "name", n = 10, sort_desc = TRUE) {
  if (sort_desc) {
    data <- data %>% arrange(desc(.data[[value_col]]))
  } else {
    data <- data %>% arrange(.data[[value_col]])
  }

  data %>%
    select({{name_col}}, {{value_col}}) %>%
    slice(1:n) %>%
    mutate(rank = row_number())
}

# Count frequencies
count_frequencies <- function(vector, sep = ";", top_n = NULL) {
  freq_table <- vector %>%
    paste(collapse = sep) %>%
    str_split(sep) %>%
    unlist() %>%
    str_trim() %>%
    .[. != ""] %>%
    table() %>%
    as.data.frame() %>%
    rename(item = `.`, freq = Freq) %>%
    arrange(desc(freq))

  if (!is.null(top_n)) {
    freq_table <- freq_table %>% slice(1:top_n)
  }

  return(freq_table)
}

# ==============================================================================
# Export Functions
# ==============================================================================

# Save table to CSV
save_table_csv <- function(df, filename, output_dir = "output/tables") {
  filepath <- here::here(output_dir, paste0(filename, ".csv"))

  # Ensure directory exists
  if (!dir.exists(here::here(output_dir))) {
    dir.create(here::here(output_dir), recursive = TRUE)
  }

  write.csv(df, filepath, row.names = FALSE, fileEncoding = "UTF-8")
  cat(sprintf("✓ Saved table: %s\n", filepath))

  return(invisible(df))
}

# Save table to Excel
save_table_excel <- function(df, filename, sheet_name = "Data", output_dir = "output/tables") {
  require(openxlsx)

  filepath <- here::here(output_dir, paste0(filename, ".xlsx"))

  # Ensure directory exists
  if (!dir.exists(here::here(output_dir))) {
    dir.create(here::here(output_dir), recursive = TRUE)
  }

  write.xlsx(df, filepath, sheetName = sheet_name, rowNames = FALSE)
  cat(sprintf("✓ Saved Excel: %s\n", filepath))

  return(invisible(df))
}

# ==============================================================================
# Network Data Helpers
# ==============================================================================

# Convert bibliometrix network matrix to igraph
convert_to_igraph <- function(net_matrix) {
  require(igraph)
  graph_from_adjacency_matrix(net_matrix, mode = "undirected", weighted = TRUE, diag = FALSE)
}

# Extract top nodes from network
get_top_nodes <- function(net, measure = "degree", n = 10) {
  require(igraph)

  scores <- switch(measure,
    "degree" = degree(net),
    "betweenness" = betweenness(net),
    "closeness" = closeness(net),
    "pagerank" = page_rank(net)$vector,
    "eigenvector" = eigen_centrality(net)$vector,
    stop("Unknown centrality measure")
  )

  top_indices <- order(scores, decreasing = TRUE)[1:min(n, length(scores))]

  data.frame(
    node = V(net)$name[top_indices],
    score = scores[top_indices],
    rank = 1:length(top_indices)
  )
}

# ==============================================================================
# Caching Functions
# ==============================================================================

# Save analysis result to cache
cache_result <- function(result, cache_name, cache_dir = "cache") {
  filepath <- here::here(cache_dir, paste0(cache_name, ".rds"))

  # Ensure directory exists
  if (!dir.exists(here::here(cache_dir))) {
    dir.create(here::here(cache_dir), recursive = TRUE)
  }

  saveRDS(result, filepath)
  cat(sprintf("✓ Cached: %s\n", cache_name))

  return(invisible(result))
}

# Load analysis result from cache
load_cached_result <- function(cache_name, cache_dir = "cache") {
  filepath <- here::here(cache_dir, paste0(cache_name, ".rds"))

  if (file.exists(filepath)) {
    cat(sprintf("✓ Loading from cache: %s\n", cache_name))
    return(readRDS(filepath))
  } else {
    return(NULL)
  }
}

# Check if cache exists
cache_exists <- function(cache_name, cache_dir = "cache") {
  filepath <- here::here(cache_dir, paste0(cache_name, ".rds"))
  file.exists(filepath)
}

# ==============================================================================
# Summary Statistics Functions
# ==============================================================================

# Create summary statistics table
create_summary_stats <- function(M) {
  summary_stats <- list(
    total_documents = nrow(M),
    total_authors = length(unique(unlist(str_split(M$AU, ";")))),
    total_sources = length(unique(M$SO)),
    year_range = paste(min(M$PY, na.rm = TRUE), max(M$PY, na.rm = TRUE), sep = "-"),
    total_citations = sum(M$TC, na.rm = TRUE),
    avg_citations = mean(M$TC, na.rm = TRUE),
    median_citations = median(M$TC, na.rm = TRUE),
    h_index = NA  # Will be calculated separately
  )

  return(as.data.frame(summary_stats))
}

# ==============================================================================
# Export
# ==============================================================================
cat("✓ Data helpers loaded successfully\n")

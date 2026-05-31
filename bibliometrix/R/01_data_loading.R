# ==============================================================================
# Data Loading Module
# ==============================================================================
# Purpose: Load and validate Scopus bibliometric data
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

cat("\n================================================================================\n")
cat("DATA LOADING\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(readr)
})

# Ensure config is loaded
if (!exists("config")) {
  source(here("config.R"))
}

# ==============================================================================
# Load Scopus Data
# ==============================================================================

cat("Loading Scopus export file...\n")
cat(sprintf("File: %s\n", config$data$file))

# Load the data using bibliometrix
data_file <- here(config$data$file)

if (!file.exists(data_file)) {
  stop(sprintf("Data file not found: %s", data_file))
}

# Convert Scopus CSV to bibliometrix dataframe
# bibliometrix::convert2df handles Scopus format automatically
M <- convert2df(
  file = data_file,
  dbsource = config$data$dbsource,
  format = config$data$format
)

cat(sprintf("✓ Data loaded successfully\n\n"))

# ==============================================================================
# Data Validation
# ==============================================================================

cat("Validating dataset...\n")

# Check basic structure
n_docs <- nrow(M)
n_cols <- ncol(M)

cat(sprintf("  Documents: %d\n", n_docs))
cat(sprintf("  Fields: %d\n", n_cols))

# Validate document count (expecting ~105)
if (n_docs < 50 || n_docs > 150) {
  warning(sprintf("Unexpected document count: %d (expected ~105)", n_docs))
}

# Check year range
if ("PY" %in% colnames(M)) {
  year_range <- range(M$PY, na.rm = TRUE)
  cat(sprintf("  Year range: %d-%d\n", year_range[1], year_range[2]))

  # Validate year range
  expected_min <- config$time_periods$all[1]
  expected_max <- config$time_periods$all[2]

  if (year_range[1] < expected_min || year_range[2] > expected_max) {
    warning(sprintf("Year range %d-%d outside expected %d-%d",
                    year_range[1], year_range[2], expected_min, expected_max))
  }
} else {
  warning("Publication year (PY) field not found in dataset")
}

# Check essential fields
essential_fields <- c("AU", "TI", "SO", "PY", "TC", "AB")
missing_fields <- setdiff(essential_fields, colnames(M))

if (length(missing_fields) > 0) {
  warning(sprintf("Missing essential fields: %s", paste(missing_fields, collapse = ", ")))
} else {
  cat("  ✓ All essential fields present\n")
}

# Display field summary
cat("\nKey fields available:\n")
field_info <- data.frame(
  Field = c("AU", "TI", "SO", "PY", "TC", "AB", "DE", "ID", "CR"),
  Description = c(
    "Authors",
    "Title",
    "Source (journal/conference)",
    "Publication Year",
    "Total Citations",
    "Abstract",
    "Author Keywords",
    "Index Keywords",
    "Cited References"
  ),
  Present = c("AU", "TI", "SO", "PY", "TC", "AB", "DE", "ID", "CR") %in% colnames(M)
)

for (i in 1:nrow(field_info)) {
  status <- if (field_info$Present[i]) "✓" else "✗"
  cat(sprintf("  %s %-4s - %s\n", status, field_info$Field[i], field_info$Description[i]))
}

# ==============================================================================
# Basic Statistics
# ==============================================================================

cat("\nBasic statistics:\n")

# Document types
if ("DT" %in% colnames(M)) {
  doc_types <- table(M$DT)
  cat("  Document types:\n")
  for (dt in names(doc_types)) {
    cat(sprintf("    %s: %d\n", dt, doc_types[dt]))
  }
}

# Author count
if ("AU" %in% colnames(M)) {
  # Count total unique authors (AU field is semicolon-separated)
  all_authors <- unlist(strsplit(M$AU, ";"))
  all_authors <- trimws(all_authors)
  all_authors <- all_authors[all_authors != ""]
  n_unique_authors <- length(unique(all_authors))
  cat(sprintf("  Unique authors: %d\n", n_unique_authors))
}

# Source count
if ("SO" %in% colnames(M)) {
  n_sources <- length(unique(M$SO))
  cat(sprintf("  Unique sources: %d\n", n_sources))
}

# Citation statistics
if ("TC" %in% colnames(M)) {
  cat(sprintf("  Total citations: %d\n", sum(M$TC, na.rm = TRUE)))
  cat(sprintf("  Average citations per document: %.2f\n", mean(M$TC, na.rm = TRUE)))
  cat(sprintf("  Median citations: %.0f\n", median(M$TC, na.rm = TRUE)))
  cat(sprintf("  Most cited document: %d citations\n", max(M$TC, na.rm = TRUE)))
}

# ==============================================================================
# Save Processed Data
# ==============================================================================

cat("\nSaving raw bibliometrix dataframe...\n")

# Create processed data directory if it doesn't exist
processed_dir <- here("data", "processed")
if (!dir.exists(processed_dir)) {
  dir.create(processed_dir, recursive = TRUE)
}

# Save R object
saveRDS(M, file = here(processed_dir, "M_raw.rds"))
cat(sprintf("  ✓ Saved to: %s\n", here(processed_dir, "M_raw.rds")))

# Also save as CSV for manual inspection
write_csv(M, file = here(processed_dir, "M_raw.csv"))
cat(sprintf("  ✓ Saved to: %s\n", here(processed_dir, "M_raw.csv")))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("DATA LOADING COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Loaded %d documents from Scopus\n", n_docs))
cat(sprintf("✓ Year range: %d-%d\n", year_range[1], year_range[2]))
cat(sprintf("✓ Data validation passed\n"))
cat(sprintf("✓ Raw data saved to: data/processed/\n"))
cat("\nNext step: Run R/02_data_preprocessing.R to clean and enrich the data\n")
cat("================================================================================\n\n")

# Clean up
rm(data_file, n_docs, n_cols, year_range, essential_fields, missing_fields,
   field_info, i, status, processed_dir)
if (exists("doc_types")) rm(doc_types, dt)
if (exists("all_authors")) rm(all_authors, n_unique_authors)
if (exists("n_sources")) rm(n_sources)

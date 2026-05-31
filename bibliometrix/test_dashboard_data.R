# ==============================================================================
# Dashboard Data Structure Test
# ==============================================================================
# Purpose: Validate all data files required by the Shiny dashboard
# Date: 2025-12-19
# ==============================================================================

library(here)

cat("\n================================================================================\n")
cat("TESTING DASHBOARD DATA STRUCTURES\n")
cat("================================================================================\n\n")

# Test 1: Check if files exist
cat("[1] Checking file existence...\n")
files_to_check <- c(
  "data/processed/M_clean.rds",
  "output/tables/descriptive_stats.rds",
  "output/tables/author_analysis.rds",
  "output/tables/thematic_analysis.rds",
  "output/tables/impact_analysis.rds",
  "output/tables/source_analysis.rds",
  "output/networks/network_analysis_complete.rds",
  "output/tables/research_gaps.rds"
)

for (file in files_to_check) {
  exists <- file.exists(here(file))
  status <- if(exists) "✓" else "✗"
  cat(sprintf("  %s %s\n", status, file))
}

# Test 2: Load data and check structure
cat("\n[2] Loading and checking data structures...\n")

M_clean <- readRDS(here("data", "processed", "M_clean.rds"))
cat(sprintf("  ✓ M_clean: %d rows, %d columns\n", nrow(M_clean), ncol(M_clean)))

results_descriptive <- readRDS(here("output", "tables", "descriptive_stats.rds"))
cat(sprintf("  ✓ results_descriptive: list with %d elements\n", length(results_descriptive)))
cat(sprintf("    Elements: %s\n", paste(names(results_descriptive), collapse = ", ")))

results_author <- readRDS(here("output", "tables", "author_analysis.rds"))
cat(sprintf("  ✓ results_author: list with %d elements\n", length(results_author)))
cat(sprintf("    Elements: %s\n", paste(names(results_author), collapse = ", ")))

results_thematic <- readRDS(here("output", "tables", "thematic_analysis.rds"))
cat(sprintf("  ✓ results_thematic: list with %d elements\n", length(results_thematic)))
cat(sprintf("    Elements: %s\n", paste(names(results_thematic), collapse = ", ")))

results_impact <- readRDS(here("output", "tables", "impact_analysis.rds"))
cat(sprintf("  ✓ results_impact: list with %d elements\n", length(results_impact)))
cat(sprintf("    Elements: %s\n", paste(names(results_impact), collapse = ", ")))

results_source <- readRDS(here("output", "tables", "source_analysis.rds"))
cat(sprintf("  ✓ results_source: list with %d elements\n", length(results_source)))
cat(sprintf("    Elements: %s\n", paste(names(results_source), collapse = ", ")))

results_network <- readRDS(here("output", "networks", "network_analysis_complete.rds"))
cat(sprintf("  ✓ results_network: list with %d elements\n", length(results_network)))
cat(sprintf("    Elements: %s\n", paste(names(results_network), collapse = ", ")))

results_gaps <- readRDS(here("output", "tables", "research_gaps.rds"))
cat(sprintf("  ✓ results_gaps: list with %d elements\n", length(results_gaps)))
cat(sprintf("    Elements: %s\n", paste(names(results_gaps), collapse = ", ")))

# Test 3: Check specific data structures needed by dashboard
cat("\n[3] Checking specific data structures for dashboard...\n")

# Check author data
cat("\n  [3.1] Author Analysis:\n")
if (!is.null(results_author$top_authors_productivity)) {
  cat(sprintf("    ✓ top_authors_productivity: %d rows\n", nrow(results_author$top_authors_productivity)))
  cat(sprintf("      Columns: %s\n", paste(names(results_author$top_authors_productivity), collapse = ", ")))

  # Check for required columns
  required_cols <- c("Author", "n_documents")
  missing <- setdiff(required_cols, names(results_author$top_authors_productivity))
  if (length(missing) > 0) {
    cat(sprintf("    ✗ Missing columns: %s\n", paste(missing, collapse = ", ")))
  } else {
    cat("    ✓ All required columns present\n")
  }
} else {
  cat("    ✗ top_authors_productivity is NULL\n")
}

if (!is.null(results_author$author_citations)) {
  cat(sprintf("    ✓ author_citations: %d rows\n", nrow(results_author$author_citations)))
  cat(sprintf("      Columns: %s\n", paste(names(results_author$author_citations), collapse = ", ")))
} else {
  cat("    ✗ author_citations is NULL\n")
}

# Check thematic data
cat("\n  [3.2] Thematic Analysis:\n")
if (!is.null(results_thematic$author_keywords_frequency)) {
  cat(sprintf("    ✓ author_keywords_frequency: %d rows\n", nrow(results_thematic$author_keywords_frequency)))
  cat(sprintf("      Columns: %s\n", paste(names(results_thematic$author_keywords_frequency), collapse = ", ")))

  # Check for required columns
  required_cols <- c("Keyword", "Frequency")
  missing <- setdiff(required_cols, names(results_thematic$author_keywords_frequency))
  if (length(missing) > 0) {
    cat(sprintf("    ✗ Missing columns: %s\n", paste(missing, collapse = ", ")))
  } else {
    cat("    ✓ All required columns present\n")
  }
} else {
  cat("    ✗ author_keywords_frequency is NULL\n")
}

if (!is.null(results_thematic$emerging_topics)) {
  cat(sprintf("    ✓ emerging_topics: %d rows\n", nrow(results_thematic$emerging_topics)))
  cat(sprintf("      Columns: %s\n", paste(names(results_thematic$emerging_topics), collapse = ", ")))
} else {
  cat("    ✗ emerging_topics is NULL\n")
}

if (!is.null(results_thematic$ai_prevalence_by_period)) {
  cat(sprintf("    ✓ ai_prevalence_by_period: %d rows\n", nrow(results_thematic$ai_prevalence_by_period)))
  cat(sprintf("      Columns: %s\n", paste(names(results_thematic$ai_prevalence_by_period), collapse = ", ")))
} else {
  cat("    ✗ ai_prevalence_by_period is NULL\n")
}

# Check source data
cat("\n  [3.3] Source Analysis:\n")
if (!is.null(results_source$top_sources)) {
  cat(sprintf("    ✓ top_sources: %d rows\n", nrow(results_source$top_sources)))
  cat(sprintf("      Columns: %s\n", paste(names(results_source$top_sources), collapse = ", ")))
} else {
  cat("    ✗ top_sources is NULL\n")
}

if (!is.null(results_source$bradford_zones)) {
  cat(sprintf("    ✓ bradford_zones: %d rows\n", nrow(results_source$bradford_zones)))
  cat(sprintf("      Columns: %s\n", paste(names(results_source$bradford_zones), collapse = ", ")))

  # Check for 'Zone' column
  if ("Zone" %in% names(results_source$bradford_zones)) {
    cat("    ✓ 'Zone' column present\n")
  } else {
    cat("    ✗ 'Zone' column missing\n")
    cat(sprintf("      Available columns: %s\n", paste(names(results_source$bradford_zones), collapse = ", ")))
  }
} else {
  cat("    ✗ bradford_zones is NULL\n")
}

# Check network data
cat("\n  [3.4] Network Analysis:\n")
if (!is.null(results_network$keyword_network)) {
  cat("    ✓ keyword_network present\n")
  if (!is.null(results_network$keyword_network$graph)) {
    cat(sprintf("      ✓ graph object: %d nodes, %d edges\n",
                vcount(results_network$keyword_network$graph),
                ecount(results_network$keyword_network$graph)))
  } else {
    cat("      ✗ graph is NULL\n")
  }
} else {
  cat("    ✗ keyword_network is NULL\n")
}

if (!is.null(results_network$author_network)) {
  cat("    ✓ author_network present\n")
  if (!is.null(results_network$author_network$graph)) {
    cat(sprintf("      ✓ graph object: %d nodes, %d edges\n",
                vcount(results_network$author_network$graph),
                ecount(results_network$author_network$graph)))
  } else {
    cat("      ✗ graph is NULL\n")
  }
} else {
  cat("    ✗ author_network is NULL\n")
}

# Test 4: Summary
cat("\n================================================================================\n")
cat("TEST SUMMARY\n")
cat("================================================================================\n\n")

cat("Data files are loaded successfully. Check the output above for any missing\n")
cat("columns or NULL values that may cause dashboard errors.\n\n")

cat("Expected issues to fix:\n")
cat("  1. Check if column names match dashboard expectations\n")
cat("  2. Check if any data frames are empty or NULL\n")
cat("  3. Verify 'Zone' column in bradford_zones\n")
cat("  4. Verify 'Author', 'Keyword', 'Frequency' columns exist\n\n")

cat("================================================================================\n")

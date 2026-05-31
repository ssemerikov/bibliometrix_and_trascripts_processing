# ==============================================================================
# Comprehensive Dashboard Component Test
# ==============================================================================
# Purpose: Test all dashboard components to ensure data compatibility
# Date: 2025-12-19
# ==============================================================================

library(here)
library(dplyr)
library(plotly)
library(igraph)

cat("\n================================================================================\n")
cat("COMPREHENSIVE DASHBOARD COMPONENT TEST\n")
cat("================================================================================\n\n")

# Load all data
cat("[1] Loading data...\n")
M_clean <- readRDS(here("data", "processed", "M_clean.rds"))
results_descriptive <- readRDS(here("output", "tables", "descriptive_stats.rds"))
results_author <- readRDS(here("output", "tables", "author_analysis.rds"))
results_thematic <- readRDS(here("output", "tables", "thematic_analysis.rds"))
results_impact <- readRDS(here("output", "tables", "impact_analysis.rds"))
results_source <- readRDS(here("output", "tables", "source_analysis.rds"))
results_network <- readRDS(here("output", "networks", "network_analysis_complete.rds"))
results_gaps <- readRDS(here("output", "tables", "research_gaps.rds"))
cat("  ✓ All data loaded\n\n")

# Test counters
tests_passed <- 0
tests_failed <- 0
errors <- character()

# Helper function
test_component <- function(name, code) {
  cat(sprintf("  Testing: %s...", name))
  result <- tryCatch({
    code
    cat(" ✓\n")
    TRUE
  }, error = function(e) {
    cat(sprintf(" ✗\n    Error: %s\n", e$message))
    errors <<- c(errors, sprintf("%s: %s", name, e$message))
    FALSE
  })

  if (result) {
    tests_passed <<- tests_passed + 1
  } else {
    tests_failed <<- tests_failed + 1
  }
}

# ==============================================================================
# TAB 1: OVERVIEW
# ==============================================================================
cat("\n[2] Testing Overview Tab Components...\n")

test_component("Total documents value box", {
  total <- nrow(M_clean)
  stopifnot(total > 0)
})

test_component("Total authors value box", {
  n_authors <- length(unique(unlist(strsplit(paste(M_clean$AU, collapse = ";"), ";"))))
  stopifnot(n_authors > 0)
})

test_component("Total citations value box", {
  citations <- sum(M_clean$TC, na.rm = TRUE)
  stopifnot(citations >= 0)
})

test_component("AI percentage value box", {
  ai_pct <- sum(M_clean$IS_AI_RELATED) / nrow(M_clean) * 100
  stopifnot(ai_pct >= 0 && ai_pct <= 100)
})

test_component("Annual production plot", {
  data <- results_descriptive$annual_production
  stopifnot(nrow(data) > 0)
  stopifnot("PY" %in% names(data))
})

test_component("Period distribution pie", {
  data <- results_descriptive$period_stats
  stopifnot(nrow(data) > 0)
})

test_component("Document types bar", {
  data <- results_descriptive$doc_type_stats
  stopifnot(nrow(data) > 0)
})

# ==============================================================================
# TAB 2: AUTHORS
# ==============================================================================
cat("\n[3] Testing Authors Tab Components...\n")

test_component("Top authors plot", {
  data <- head(results_author$top_authors, 15)
  stopifnot(nrow(data) > 0)
  stopifnot(all(c("Author", "n_documents") %in% names(data)))
  # Test plot creation
  p <- plot_ly(data, x = ~n_documents, y = ~reorder(Author, n_documents), type = 'bar')
  stopifnot(!is.null(p))
})

test_component("Cited authors plot", {
  data <- head(results_author$author_citations, 15)
  stopifnot(nrow(data) > 0)
  stopifnot(all(c("Author", "total_citations") %in% names(data)))
})

test_component("Authors table", {
  data <- head(results_author$top_authors, 50)
  stopifnot(nrow(data) > 0)
})

test_component("Author network", {
  stopifnot(!is.null(results_network$author_network))
  stopifnot(!is.null(results_network$author_network$graph))
  net <- results_network$author_network$graph
  stopifnot(vcount(net) > 0)
})

# ==============================================================================
# TAB 3: KEYWORDS
# ==============================================================================
cat("\n[4] Testing Keywords Tab Components...\n")

test_component("Keyword cloud data", {
  data <- head(results_thematic$keyword_freq_de, 100)
  stopifnot(nrow(data) > 0)
  stopifnot(all(c("Keyword", "Frequency") %in% names(data)))
})

test_component("Keyword bar plot", {
  data <- head(results_thematic$keyword_freq_de, 20)
  stopifnot(nrow(data) > 0)
  p <- plot_ly(data, x = ~Frequency, y = ~reorder(Keyword, Frequency), type = 'bar')
  stopifnot(!is.null(p))
})

test_component("Emerging topics plot", {
  data <- results_thematic$emerging_topics %>%
    filter(Category == "Emerging") %>%
    head(15)
  stopifnot(all(c("Keyword", "Growth") %in% names(data)))
})

test_component("AI trends plot", {
  data <- results_thematic$ai_by_period
  stopifnot(nrow(data) > 0)
  stopifnot(all(c("TIME_PERIOD", "pct_ai") %in% names(data)))
  p <- plot_ly(data, x = ~TIME_PERIOD, y = ~pct_ai, type = 'scatter')
  stopifnot(!is.null(p))
})

# ==============================================================================
# TAB 4: SOURCES
# ==============================================================================
cat("\n[5] Testing Sources Tab Components...\n")

test_component("Top sources bar", {
  data <- head(results_source$top_sources, 15)
  stopifnot(nrow(data) > 0)
  stopifnot(all(c("SO", "n_documents") %in% names(data)))
})

test_component("Bradford zones pie", {
  data <- results_source$bradford_zones
  stopifnot(nrow(data) > 0)
  stopifnot("bradford_zone" %in% names(data))

  # Test aggregation
  bradford_summary <- data %>%
    group_by(bradford_zone) %>%
    summarise(N_Sources = n(), .groups = 'drop')
  stopifnot(nrow(bradford_summary) > 0)

  p <- plot_ly(bradford_summary, labels = ~bradford_zone, values = ~N_Sources, type = 'pie')
  stopifnot(!is.null(p))
})

test_component("Sources table", {
  data <- head(results_source$top_sources, 50)
  stopifnot(nrow(data) > 0)
})

# ==============================================================================
# TAB 5: NETWORKS
# ==============================================================================
cat("\n[6] Testing Networks Tab Components...\n")

test_component("Keyword network", {
  stopifnot(!is.null(results_network$keyword_network))
  stopifnot(!is.null(results_network$keyword_network$graph))
  net <- results_network$keyword_network$graph
  stopifnot(vcount(net) > 0)
  stopifnot(ecount(net) > 0)
})

test_component("Co-citation network", {
  stopifnot(!is.null(results_network$cocitation_network))
  stopifnot(!is.null(results_network$cocitation_network$graph))
})

test_component("Coupling network", {
  stopifnot(!is.null(results_network$coupling_network))
  stopifnot(!is.null(results_network$coupling_network$graph))
})

test_component("Network summary", {
  stopifnot(!is.null(results_network$network_summary))
  stopifnot(nrow(results_network$network_summary) > 0)
})

# ==============================================================================
# TAB 6: IMPACT
# ==============================================================================
cat("\n[7] Testing Impact Tab Components...\n")

test_component("Top cited documents", {
  data <- head(results_impact$top_cited, 20)
  stopifnot(nrow(data) > 0)
})

test_component("Citation distribution", {
  citations <- M_clean$TC
  stopifnot(length(citations) > 0)
})

test_component("Citation trends", {
  data <- results_impact$citation_trends
  stopifnot(nrow(data) > 0)
})

test_component("Impact by period", {
  data <- results_impact$impact_by_period
  stopifnot(nrow(data) > 0)
})

# ==============================================================================
# TAB 7: TRENDS
# ==============================================================================
cat("\n[8] Testing Trends Tab Components...\n")

test_component("Research gaps data", {
  stopifnot(!is.null(results_gaps$gaps_summary))
  stopifnot(nrow(results_gaps$gaps_summary) > 0)
})

test_component("Future recommendations", {
  stopifnot(!is.null(results_gaps$future_recommendations))
  stopifnot(nrow(results_gaps$future_recommendations) > 0)
})

# ==============================================================================
# SUMMARY
# ==============================================================================
cat("\n================================================================================\n")
cat("TEST RESULTS SUMMARY\n")
cat("================================================================================\n\n")

cat(sprintf("✓ Tests Passed: %d\n", tests_passed))
cat(sprintf("✗ Tests Failed: %d\n", tests_failed))
cat(sprintf("Total Tests: %d\n", tests_passed + tests_failed))

if (tests_failed > 0) {
  cat("\nFailed Tests:\n")
  for (err in errors) {
    cat(sprintf("  • %s\n", err))
  }
  cat("\n")
}

success_rate <- (tests_passed / (tests_passed + tests_failed)) * 100
cat(sprintf("\nSuccess Rate: %.1f%%\n", success_rate))

if (success_rate == 100) {
  cat("\n✓ ALL TESTS PASSED - Dashboard is ready for use!\n")
} else if (success_rate >= 90) {
  cat("\n⚠ Most tests passed - Dashboard should work with minor issues\n")
} else {
  cat("\n✗ Several tests failed - Dashboard needs fixes\n")
}

cat("\n================================================================================\n")

# Return exit code
if (success_rate < 100) {
  quit(status = 1)
}

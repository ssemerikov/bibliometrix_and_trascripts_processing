# ==============================================================================
# Institution Analysis Module
# ==============================================================================
# Purpose: Analyze institutional affiliations and country collaboration
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("INSTITUTION & COUNTRY ANALYSIS\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(tidyr)
  library(stringr)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))

# Create results list
results_institution <- list()

# ==============================================================================
# 1. Country Analysis
# ==============================================================================

cat("1. Analyzing country distribution...\n")

if ("AU_CO" %in% colnames(M_clean) && !all(is.na(M_clean$AU_CO))) {
  # Extract all countries
  all_countries <- unlist(strsplit(M_clean$AU_CO, ";"))
  all_countries <- trimws(all_countries)
  all_countries <- all_countries[all_countries != "" & !is.na(all_countries)]

  country_stats <- as.data.frame(table(all_countries))
  colnames(country_stats) <- c("Country", "n_documents")
  country_stats <- country_stats %>%
    arrange(desc(n_documents)) %>%
    mutate(
      pct = n_documents / nrow(M_clean) * 100,
      # Calculate total citations for each country
      total_citations = sapply(Country, function(c) {
        docs_with_country <- grepl(c, M_clean$AU_CO, fixed = TRUE)
        sum(M_clean$TC[docs_with_country], na.rm = TRUE)
      }),
      avg_citations = total_citations / n_documents
    )

  results_institution$country_stats <- country_stats

  top_countries <- head(country_stats, config$top_n$countries)

  cat(sprintf("  ✓ Identified %d unique countries\n", nrow(country_stats)))
  cat(sprintf("  • Top country: %s (%d documents, %.1f%%)\n",
              country_stats$Country[1],
              country_stats$n_documents[1],
              country_stats$pct[1]))

  # Country productivity over time
  country_timeline <- data.frame()
  top_country_list <- head(country_stats$Country, 10)

  for (country in top_country_list) {
    country_docs <- M_clean[grepl(country, M_clean$AU_CO, fixed = TRUE), ]
    timeline <- country_docs %>%
      group_by(PY) %>%
      summarise(n = n()) %>%
      mutate(Country = country)
    country_timeline <- rbind(country_timeline, timeline)
  }

  results_institution$country_timeline <- country_timeline

} else {
  cat("  ⚠ Country information not available in dataset\n")
  cat("  Attempting to extract from affiliation field...\n")

  # Try to extract countries from affiliation strings
  if ("C1" %in% colnames(M_clean) || "AU_UN" %in% colnames(M_clean)) {
    # This is a fallback - would need more sophisticated parsing
    cat("  ⓘ Manual country extraction would be needed\n")
    results_institution$country_stats <- NULL
  } else {
    results_institution$country_stats <- NULL
  }
}

# ==============================================================================
# 2. Institution/University Analysis
# ==============================================================================

cat("\n2. Analyzing institutional affiliations...\n")

if ("AU_UN" %in% colnames(M_clean)) {
  # Extract all affiliations
  all_affiliations <- unlist(strsplit(M_clean$AU_UN, ";"))
  all_affiliations <- trimws(all_affiliations)
  all_affiliations <- all_affiliations[all_affiliations != "" & !is.na(all_affiliations)]

  # Count institutions
  institution_stats <- as.data.frame(table(all_affiliations))
  colnames(institution_stats) <- c("Institution", "n_documents")
  institution_stats <- institution_stats %>%
    arrange(desc(n_documents)) %>%
    head(config$top_n$institutions)

  results_institution$institution_stats <- institution_stats

  cat(sprintf("  ✓ Identified %d unique institutions\n",
              length(unique(all_affiliations))))
  cat(sprintf("  • Most productive: %s (%d documents)\n",
              institution_stats$Institution[1],
              institution_stats$n_documents[1]))

} else {
  cat("  ⚠ Affiliation information not fully available\n")
  results_institution$institution_stats <- NULL
}

# ==============================================================================
# 3. Country Collaboration Analysis
# ==============================================================================

cat("\n3. Analyzing international collaboration...\n")

if ("AU_CO" %in% colnames(M_clean) && !all(is.na(M_clean$AU_CO))) {
  # Identify documents with multiple countries
  M_clean$n_countries <- str_count(M_clean$AU_CO, ";") + 1
  M_clean$n_countries[is.na(M_clean$AU_CO) | M_clean$AU_CO == ""] <- 0

  collab_stats <- M_clean %>%
    summarise(
      total_docs = n(),
      docs_with_countries = sum(n_countries > 0),
      single_country = sum(n_countries == 1),
      multi_country = sum(n_countries > 1),
      pct_international = sum(n_countries > 1) / sum(n_countries > 0) * 100,
      avg_countries = mean(n_countries[n_countries > 0], na.rm = TRUE)
    )

  results_institution$collab_stats <- collab_stats

  cat(sprintf("  • Documents with country info: %d\n",
              collab_stats$docs_with_countries))
  cat(sprintf("  • International collaborations: %d (%.1f%%)\n",
              collab_stats$multi_country,
              collab_stats$pct_international))

  # Most frequent country pairs
  if (collab_stats$multi_country > 0) {
    multi_country_docs <- M_clean[M_clean$n_countries > 1, ]
    country_pairs <- data.frame()

    for (i in 1:nrow(multi_country_docs)) {
      countries <- unlist(strsplit(multi_country_docs$AU_CO[i], ";"))
      countries <- trimws(countries)
      countries <- countries[countries != ""]

      if (length(countries) >= 2) {
        # Generate all pairs
        pairs <- combn(sort(countries), 2, simplify = FALSE)
        for (pair in pairs) {
          country_pairs <- rbind(country_pairs, data.frame(
            Country1 = pair[1],
            Country2 = pair[2]
          ))
        }
      }
    }

    if (nrow(country_pairs) > 0) {
      country_pairs_summary <- country_pairs %>%
        group_by(Country1, Country2) %>%
        summarise(n = n(), .groups = "drop") %>%
        arrange(desc(n)) %>%
        head(10)

      results_institution$country_pairs <- country_pairs_summary
      cat(sprintf("  ✓ Identified %d unique country collaborations\n",
                  nrow(country_pairs_summary)))
    }
  }

} else {
  cat("  ⚠ Cannot analyze international collaboration without country data\n")
  results_institution$collab_stats <- NULL
}

# ==============================================================================
# 4. Regional Analysis
# ==============================================================================

cat("\n4. Performing regional analysis...\n")

if (!is.null(results_institution$country_stats)) {
  # Define regions (simplified)
  region_mapping <- data.frame(
    Region = c(
      "North America", "Europe", "Asia", "Oceania",
      "South America", "Africa", "Middle East"
    )
  )

  # This would require a comprehensive country-to-region mapping
  # For now, provide a placeholder
  cat("  ⓘ Regional mapping requires comprehensive country classification\n")
  results_institution$regional_stats <- NULL

} else {
  cat("  ⚠ Regional analysis not possible without country data\n")
  results_institution$regional_stats <- NULL
}

# ==============================================================================
# 5. Institution Collaboration Network Stats
# ==============================================================================

cat("\n5. Analyzing institutional collaboration patterns...\n")

if (!is.null(results_institution$institution_stats)) {
  # Count institutions per document
  M_clean$n_institutions <- str_count(M_clean$AU_UN, ";") + 1
  M_clean$n_institutions[is.na(M_clean$AU_UN) | M_clean$AU_UN == ""] <- 0

  inst_collab <- M_clean %>%
    summarise(
      docs_with_affiliations = sum(n_institutions > 0),
      single_institution = sum(n_institutions == 1),
      multi_institution = sum(n_institutions > 1),
      pct_inter_institutional = sum(n_institutions > 1) / sum(n_institutions > 0) * 100,
      avg_institutions = mean(n_institutions[n_institutions > 0], na.rm = TRUE)
    )

  results_institution$inst_collab <- inst_collab

  cat(sprintf("  • Inter-institutional collaborations: %d (%.1f%%)\n",
              inst_collab$multi_institution,
              inst_collab$pct_inter_institutional))

} else {
  cat("  ⚠ Cannot analyze institutional collaboration\n")
  results_institution$inst_collab <- NULL
}

# ==============================================================================
# 6. Country Impact Analysis
# ==============================================================================

cat("\n6. Analyzing country impact metrics...\n")

if (!is.null(results_institution$country_stats)) {
  # Calculate impact metrics by country
  country_impact <- results_institution$country_stats %>%
    mutate(
      h_index = sapply(Country, function(c) {
        docs_with_country <- grepl(c, M_clean$AU_CO, fixed = TRUE)
        citations <- sort(M_clean$TC[docs_with_country], decreasing = TRUE)
        sum(citations >= seq_along(citations))
      })
    ) %>%
    arrange(desc(total_citations))

  results_institution$country_impact <- country_impact

  cat(sprintf("  ✓ Calculated impact metrics for %d countries\n",
              nrow(country_impact)))
  cat(sprintf("  • Highest impact country: %s (h-index: %d)\n",
              country_impact$Country[1],
              country_impact$h_index[1]))

} else {
  cat("  ⚠ Country impact analysis not available\n")
  results_institution$country_impact <- NULL
}

# ==============================================================================
# 7. Corresponding Author Analysis
# ==============================================================================

cat("\n7. Analyzing corresponding author patterns...\n")

if ("RP" %in% colnames(M_clean) || "C1" %in% colnames(M_clean)) {
  # This would require parsing the reprint/correspondence information
  cat("  ⓘ Corresponding author analysis requires field parsing\n")
  results_institution$corresponding_stats <- NULL
} else {
  cat("  ⚠ Corresponding author information not available\n")
  results_institution$corresponding_stats <- NULL
}

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving institution analysis results...\n")

tables_dir <- here(config$output$tables_dir)
if (!dir.exists(tables_dir)) {
  dir.create(tables_dir, recursive = TRUE)
}

# Save all results
saveRDS(results_institution, file = here(tables_dir, "institution_analysis.rds"))

# Export available tables
if (!is.null(results_institution$country_stats)) {
  write.csv(results_institution$country_stats,
            file = here(tables_dir, "country_productivity.csv"),
            row.names = FALSE)
}

if (!is.null(results_institution$institution_stats)) {
  write.csv(results_institution$institution_stats,
            file = here(tables_dir, "top_institutions.csv"),
            row.names = FALSE)
}

if (!is.null(results_institution$country_pairs)) {
  write.csv(results_institution$country_pairs,
            file = here(tables_dir, "country_collaborations.csv"),
            row.names = FALSE)
}

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("INSTITUTION & COUNTRY ANALYSIS COMPLETE\n")
cat("================================================================================\n")

if (!is.null(results_institution$country_stats)) {
  cat(sprintf("✓ Analyzed %d unique countries\n",
              nrow(results_institution$country_stats)))
  cat(sprintf("  • Top country: %s (%d documents)\n",
              results_institution$country_stats$Country[1],
              results_institution$country_stats$n_documents[1]))
}

if (!is.null(results_institution$institution_stats)) {
  cat(sprintf("✓ Analyzed institutional affiliations\n"))
  cat(sprintf("  • Top institution: %s\n",
              results_institution$institution_stats$Institution[1]))
}

if (!is.null(results_institution$collab_stats)) {
  cat(sprintf("✓ International collaboration: %.1f%%\n",
              results_institution$collab_stats$pct_international))
}

cat("\nNext: Run R/06_thematic_analysis.R (CRITICAL)\n")
cat("================================================================================\n\n")

# Clean up
rm(tables_dir)
if (exists("all_countries")) rm(all_countries)
if (exists("country_stats")) rm(country_stats)
if (exists("all_affiliations")) rm(all_affiliations)
if (exists("institution_stats")) rm(institution_stats)
if (exists("collab_stats")) rm(collab_stats)
if (exists("country")) rm(country)
if (exists("i")) rm(i)

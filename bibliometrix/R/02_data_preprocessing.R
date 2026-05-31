# ==============================================================================
# Data Preprocessing Module
# ==============================================================================
# Purpose: Clean, normalize, and enrich bibliometric data
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

cat("\n================================================================================\n")
cat("DATA PREPROCESSING\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(lubridate)
})

# Ensure config and M are loaded
if (!exists("config")) {
  source(here("config.R"))
}

if (!exists("M")) {
  cat("Loading raw data...\n")
  M <- readRDS(here("data", "processed", "M_raw.rds"))
}

# ==============================================================================
# Data Cleaning
# ==============================================================================

cat("Step 1: Cleaning and standardizing data...\n")

# Create a copy for preprocessing
M_clean <- M

# 1. Standardize author names (already done by bibliometrix, but ensure consistency)
if ("AU" %in% colnames(M_clean)) {
  # Authors are in "LASTNAME INITIALS" format
  # bibliometrix handles this, but we can do additional cleaning if needed
  cat("  ✓ Author names standardized\n")
}

# 2. Normalize keywords (make case-consistent for Ukrainian)
if ("DE" %in% colnames(M_clean)) {
  # Author keywords - normalize to title case for consistency
  M_clean$DE <- str_to_title(M_clean$DE)
  cat("  ✓ Author keywords normalized\n")
}

if ("ID" %in% colnames(M_clean)) {
  # Index keywords (Keywords Plus) - normalize
  M_clean$ID <- str_to_title(M_clean$ID)
  cat("  ✓ Index keywords normalized\n")
}

# 3. Clean and standardize country information
if ("AU_CO" %in% colnames(M_clean)) {
  # Country codes are already extracted by bibliometrix
  cat("  ✓ Country information available\n")
} else {
  cat("  ⚠ Country information not available\n")
}

# 4. Handle missing abstracts
if ("AB" %in% colnames(M_clean)) {
  n_missing_abs <- sum(is.na(M_clean$AB) | M_clean$AB == "")
  if (n_missing_abs > 0) {
    cat(sprintf("  ⚠ %d documents without abstracts\n", n_missing_abs))
  } else {
    cat("  ✓ All documents have abstracts\n")
  }
}

# ==============================================================================
# Time Period Classification
# ==============================================================================

cat("\nStep 2: Adding time period classification...\n")

# Add time period based on publication year
M_clean <- M_clean %>%
  mutate(
    TIME_PERIOD = case_when(
      PY >= config$time_periods$traditional[1] & PY <= config$time_periods$traditional[2] ~ "Traditional",
      PY >= config$time_periods$transition[1] & PY <= config$time_periods$transition[2] ~ "Transition",
      PY >= config$time_periods$ai_era[1] & PY <= config$time_periods$ai_era[2] ~ "AI Era",
      TRUE ~ "Other"
    )
  )

# Display time period distribution
period_counts <- table(M_clean$TIME_PERIOD)
cat("  Time period distribution:\n")
for (period in names(period_counts)) {
  cat(sprintf("    %s: %d documents\n", period, period_counts[period]))
}

# ==============================================================================
# Calculate Enriched Metrics
# ==============================================================================

cat("\nStep 3: Calculating enriched metrics...\n")

# Current year for calculations
current_year <- year(Sys.Date())

# 1. Document age (years since publication)
M_clean <- M_clean %>%
  mutate(
    DOC_AGE = current_year - PY
  )

cat(sprintf("  ✓ Document age calculated (range: %d-%d years)\n",
            min(M_clean$DOC_AGE, na.rm = TRUE),
            max(M_clean$DOC_AGE, na.rm = TRUE)))

# 2. Normalized citations (citations per year since publication)
M_clean <- M_clean %>%
  mutate(
    TC_PER_YEAR = ifelse(DOC_AGE > 0, TC / DOC_AGE, TC),
    TC_PER_YEAR = round(TC_PER_YEAR, 2)
  )

cat(sprintf("  ✓ Normalized citations calculated (avg: %.2f citations/year)\n",
            mean(M_clean$TC_PER_YEAR, na.rm = TRUE)))

# 3. Citation percentile within each time period
M_clean <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  mutate(
    TC_PERCENTILE = percent_rank(TC) * 100
  ) %>%
  ungroup()

cat("  ✓ Citation percentiles calculated within time periods\n")

# 4. Add impact category
M_clean <- M_clean %>%
  mutate(
    IMPACT_CATEGORY = case_when(
      TC_PERCENTILE >= 90 ~ "High Impact",
      TC_PERCENTILE >= 70 ~ "Medium-High Impact",
      TC_PERCENTILE >= 50 ~ "Medium Impact",
      TC_PERCENTILE >= 30 ~ "Medium-Low Impact",
      TRUE ~ "Low Impact"
    )
  )

impact_dist <- table(M_clean$IMPACT_CATEGORY)
cat("  Impact distribution:\n")
for (cat_name in names(impact_dist)) {
  cat(sprintf("    %s: %d\n", cat_name, impact_dist[cat_name]))
}

# ==============================================================================
# AI/LLM Classification
# ==============================================================================

cat("\nStep 4: Identifying AI/LLM-related documents...\n")

# Create AI/LLM keyword pattern (case-insensitive)
ai_pattern <- paste(config$ai_keywords, collapse = "|")

# Check title, abstract, and keywords for AI/LLM terms
M_clean <- M_clean %>%
  mutate(
    IS_AI_RELATED = (
      str_detect(str_to_lower(TI), ai_pattern) |
        str_detect(str_to_lower(AB %||% ""), ai_pattern) |
        str_detect(str_to_lower(DE %||% ""), ai_pattern) |
        str_detect(str_to_lower(ID %||% ""), ai_pattern)
    )
  )

n_ai_docs <- sum(M_clean$IS_AI_RELATED, na.rm = TRUE)
pct_ai <- round(n_ai_docs / nrow(M_clean) * 100, 1)

cat(sprintf("  ✓ AI/LLM-related documents: %d (%.1f%%)\n", n_ai_docs, pct_ai))

# AI documents by time period
ai_by_period <- M_clean %>%
  group_by(TIME_PERIOD) %>%
  summarise(
    total = n(),
    ai_related = sum(IS_AI_RELATED, na.rm = TRUE),
    pct = round(ai_related / total * 100, 1)
  )

cat("  AI/LLM distribution by period:\n")
for (i in 1:nrow(ai_by_period)) {
  cat(sprintf("    %s: %d/%d (%.1f%%)\n",
              ai_by_period$TIME_PERIOD[i],
              ai_by_period$ai_related[i],
              ai_by_period$total[i],
              ai_by_period$pct[i]))
}

# ==============================================================================
# Data Quality Checks
# ==============================================================================

cat("\nStep 5: Data quality validation...\n")

# Check for duplicates by DOI
if ("DI" %in% colnames(M_clean)) {
  dois <- M_clean$DI[!is.na(M_clean$DI) & M_clean$DI != ""]
  n_duplicates <- sum(duplicated(dois))
  if (n_duplicates > 0) {
    cat(sprintf("  ⚠ Found %d duplicate DOIs\n", n_duplicates))
  } else {
    cat("  ✓ No duplicate DOIs found\n")
  }
}

# Check data completeness
completeness <- data.frame(
  Field = c("Title", "Authors", "Year", "Source", "Abstract", "Keywords"),
  Column = c("TI", "AU", "PY", "SO", "AB", "DE"),
  Complete = 0,
  Missing = 0,
  Pct_Complete = 0
)

for (i in 1:nrow(completeness)) {
  col <- completeness$Column[i]
  if (col %in% colnames(M_clean)) {
    missing <- sum(is.na(M_clean[[col]]) | M_clean[[col]] == "")
    complete <- nrow(M_clean) - missing
    completeness$Complete[i] <- complete
    completeness$Missing[i] <- missing
    completeness$Pct_Complete[i] <- round(complete / nrow(M_clean) * 100, 1)
  }
}

cat("\n  Data completeness:\n")
for (i in 1:nrow(completeness)) {
  cat(sprintf("    %-10s: %3d/%d (%.1f%%)\n",
              completeness$Field[i],
              completeness$Complete[i],
              nrow(M_clean),
              completeness$Pct_Complete[i]))
}

# ==============================================================================
# Create Analysis Subsets
# ==============================================================================

cat("\nStep 6: Creating analysis subsets...\n")

# AI-related documents only
M_ai <- M_clean %>%
  filter(IS_AI_RELATED == TRUE)

cat(sprintf("  ✓ M_ai created: %d AI/LLM-related documents\n", nrow(M_ai)))

# Recent documents (2020+)
M_recent <- M_clean %>%
  filter(PY >= 2020)

cat(sprintf("  ✓ M_recent created: %d documents from 2020+\n", nrow(M_recent)))

# High-impact documents
M_high_impact <- M_clean %>%
  filter(IMPACT_CATEGORY %in% c("High Impact", "Medium-High Impact"))

cat(sprintf("  ✓ M_high_impact created: %d high-impact documents\n", nrow(M_high_impact)))

# ==============================================================================
# Save Preprocessed Data
# ==============================================================================

cat("\nStep 7: Saving preprocessed data...\n")

processed_dir <- here("data", "processed")

# Save main cleaned dataset
saveRDS(M_clean, file = here(processed_dir, "M_clean.rds"))
cat(sprintf("  ✓ M_clean saved (%d documents)\n", nrow(M_clean)))

# Save subsets
saveRDS(M_ai, file = here(processed_dir, "M_ai.rds"))
cat(sprintf("  ✓ M_ai saved (%d documents)\n", nrow(M_ai)))

saveRDS(M_recent, file = here(processed_dir, "M_recent.rds"))
cat(sprintf("  ✓ M_recent saved (%d documents)\n", nrow(M_recent)))

saveRDS(M_high_impact, file = here(processed_dir, "M_high_impact.rds"))
cat(sprintf("  ✓ M_high_impact saved (%d documents)\n", nrow(M_high_impact)))

# Export summary table as CSV
summary_table <- M_clean %>%
  select(
    SR, # Short reference (unique ID)
    AU, TI, SO, PY, TC, # Basic bibliographic info
    TIME_PERIOD, DOC_AGE, TC_PER_YEAR, TC_PERCENTILE, # Calculated metrics
    IMPACT_CATEGORY, IS_AI_RELATED # Classifications
  )

write.csv(summary_table, file = here(processed_dir, "summary_table.csv"), row.names = FALSE)
cat("  ✓ Summary table exported to CSV\n")

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("DATA PREPROCESSING COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Cleaned and enriched %d documents\n", nrow(M_clean)))
cat("\nNew fields added:\n")
cat("  • TIME_PERIOD: Traditional / Transition / AI Era classification\n")
cat("  • DOC_AGE: Years since publication\n")
cat("  • TC_PER_YEAR: Normalized citations per year\n")
cat("  • TC_PERCENTILE: Citation percentile within time period\n")
cat("  • IMPACT_CATEGORY: Impact classification (High/Medium/Low)\n")
cat("  • IS_AI_RELATED: AI/LLM topic indicator\n")
cat("\nDatasets created:\n")
cat(sprintf("  • M_clean: Full dataset (%d docs)\n", nrow(M_clean)))
cat(sprintf("  • M_ai: AI-related subset (%d docs)\n", nrow(M_ai)))
cat(sprintf("  • M_recent: Recent documents 2020+ (%d docs)\n", nrow(M_recent)))
cat(sprintf("  • M_high_impact: High-impact documents (%d docs)\n", nrow(M_high_impact)))
cat("\nAll data saved to: data/processed/\n")
cat("\nNext step: Run analysis modules (R/03-11)\n")
cat("================================================================================\n\n")

# Clean up temporary variables
rm(current_year, period_counts, ai_pattern, n_ai_docs, pct_ai, ai_by_period,
   dois, n_duplicates, completeness, i, col, missing, complete, processed_dir, summary_table)
if (exists("cat_name")) rm(cat_name)
if (exists("impact_dist")) rm(impact_dist)

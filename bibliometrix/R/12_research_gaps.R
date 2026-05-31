# ==============================================================================
# Research Gap Analysis Module
# ==============================================================================
# Purpose: Identify research gaps and generate future research recommendations
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("RESEARCH GAP ANALYSIS\n")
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

# Create results list
results_gaps <- list()

# ==============================================================================
# 1. Temporal Gap Analysis
# ==============================================================================

cat("1. Analyzing temporal gaps...\n")

# Analyze publication activity by year
temporal_analysis <- M_clean %>%
  group_by(PY) %>%
  summarise(
    n_docs = n(),
    ai_docs = sum(IS_AI_RELATED),
    pct_ai = sum(IS_AI_RELATED) / n() * 100,
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE)
  ) %>%
  arrange(PY)

# Identify gaps
temporal_gaps <- data.frame(
  Gap_Type = character(),
  Description = character(),
  Period = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Gap 1: Low publication years (< 2 docs/year before 2020)
low_pub_years <- temporal_analysis %>%
  filter(PY < 2020 & n_docs < 3) %>%
  pull(PY)

if (length(low_pub_years) > 0) {
  temporal_gaps <- rbind(temporal_gaps, data.frame(
    Gap_Type = "Low Publication Activity",
    Description = "Years with minimal research output before AI era",
    Period = paste(range(low_pub_years), collapse = "-"),
    Evidence = sprintf("%d years with <3 publications", length(low_pub_years))
  ))
}

# Gap 2: Pre-AI era underexplored period
pre_ai_low <- temporal_analysis %>%
  filter(PY < 2015 & pct_ai < 70)

if (nrow(pre_ai_low) > 0) {
  temporal_gaps <- rbind(temporal_gaps, data.frame(
    Gap_Type = "Pre-AI Methods Underexplored",
    Description = "Traditional automated assessment methods (pre-2015) deserve revisiting",
    Period = "1998-2014",
    Evidence = sprintf("%.0f%% non-AI methods in early period",
                      100 - mean(pre_ai_low$pct_ai))
  ))
}

# Gap 3: Missing years (years with zero publications in range)
all_years <- seq(min(M_clean$PY), max(M_clean$PY))
pub_years <- unique(M_clean$PY)
missing_years <- setdiff(all_years, pub_years)

if (length(missing_years) > 0) {
  temporal_gaps <- rbind(temporal_gaps, data.frame(
    Gap_Type = "Missing Publication Years",
    Description = "Years with no publications in dataset",
    Period = paste(missing_years, collapse = ", "),
    Evidence = sprintf("%d missing years", length(missing_years))
  ))
}

results_gaps$temporal_gaps <- temporal_gaps

cat(sprintf("  ✓ Identified %d temporal gaps\n", nrow(temporal_gaps)))

# ==============================================================================
# 2. Thematic Gap Analysis
# ==============================================================================

cat("\n2. Analyzing thematic gaps...\n")

# Extract all keywords
all_keywords <- unlist(strsplit(M_clean$DE, ";"))
all_keywords <- trimws(all_keywords)
all_keywords <- all_keywords[all_keywords != "" & !is.na(all_keywords)]

keyword_freq <- as.data.frame(table(all_keywords))
colnames(keyword_freq) <- c("Keyword", "Frequency")
keyword_freq <- keyword_freq %>%
  arrange(desc(Frequency)) %>%
  mutate(Pct = Frequency / nrow(M_clean) * 100)

# Analyze keyword combinations (co-occurrence patterns)
# Identify isolated topics (high frequency but low co-occurrence)

thematic_gaps <- data.frame(
  Gap_Type = character(),
  Topic = character(),
  Description = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Gap 1: High-frequency keywords with declining presence
traditional_kw <- M_clean %>%
  filter(TIME_PERIOD == "Traditional") %>%
  pull(DE) %>%
  paste(collapse = ";") %>%
  strsplit(";") %>%
  unlist() %>%
  trimws()

ai_era_kw <- M_clean %>%
  filter(TIME_PERIOD == "AI Era") %>%
  pull(DE) %>%
  paste(collapse = ";") %>%
  strsplit(";") %>%
  unlist() %>%
  trimws()

trad_freq <- table(traditional_kw)
ai_freq <- table(ai_era_kw)

# Find keywords declining from traditional to AI era
common_kw <- intersect(names(trad_freq), names(ai_freq))
declining <- sapply(common_kw, function(kw) {
  trad_pct <- as.numeric(trad_freq[kw]) / sum(M_clean$TIME_PERIOD == "Traditional") * 100
  ai_pct <- as.numeric(ai_freq[kw]) / sum(M_clean$TIME_PERIOD == "AI Era") * 100
  decline <- trad_pct - ai_pct
  if (trad_pct > 5 && decline > 3) return(decline) else return(0)
})

declining_topics <- names(sort(declining[declining > 0], decreasing = TRUE))

if (length(declining_topics) > 0) {
  for (topic in head(declining_topics, 5)) {
    thematic_gaps <- rbind(thematic_gaps, data.frame(
      Gap_Type = "Declining Research Topic",
      Topic = topic,
      Description = sprintf("Once popular topic seeing reduced attention in AI era"),
      Evidence = sprintf("%.1f%% decline from Traditional to AI Era", declining[topic])
    ))
  }
}

# Gap 2: Underrepresented AI/LLM applications
ai_related_kw <- c("ChatGPT", "GPT", "Large Language Model", "LLM", "Generative AI",
                   "Code Generation", "AI-Assisted", "Neural", "Deep Learning",
                   "Machine Learning", "Natural Language Processing")

ai_coverage <- sapply(ai_related_kw, function(kw) {
  sum(grepl(kw, M_clean$DE, ignore.case = TRUE))
})

underrepresented_ai <- names(ai_coverage[ai_coverage < 3 & ai_coverage > 0])

if (length(underrepresented_ai) > 0) {
  for (topic in underrepresented_ai) {
    thematic_gaps <- rbind(thematic_gaps, data.frame(
      Gap_Type = "Emerging AI Topic - Underexplored",
      Topic = topic,
      Description = sprintf("AI/LLM application with limited research"),
      Evidence = sprintf("%d publications (low coverage)", ai_coverage[topic])
    ))
  }
}

# Gap 3: Missing combinations (important topic pairs not explored together)
important_topics <- c("Automated Assessment", "Feedback", "LLM", "ChatGPT",
                     "Programming", "Education", "Code Quality")

missing_combinations <- data.frame(
  Topic1 = character(),
  Topic2 = character(),
  Count = integer(),
  stringsAsFactors = FALSE
)

for (i in 1:(length(important_topics)-1)) {
  for (j in (i+1):length(important_topics)) {
    t1 <- important_topics[i]
    t2 <- important_topics[j]
    count <- sum(grepl(t1, M_clean$DE, ignore.case = TRUE) &
                 grepl(t2, M_clean$DE, ignore.case = TRUE))
    missing_combinations <- rbind(missing_combinations, data.frame(
      Topic1 = t1,
      Topic2 = t2,
      Count = count
    ))
  }
}

# Find combinations with 0 or very low count
rare_combos <- missing_combinations %>%
  filter(Count <= 2) %>%
  arrange(Count)

if (nrow(rare_combos) > 0) {
  for (i in 1:min(5, nrow(rare_combos))) {
    thematic_gaps <- rbind(thematic_gaps, data.frame(
      Gap_Type = "Missing Topic Combination",
      Topic = paste(rare_combos$Topic1[i], "+", rare_combos$Topic2[i]),
      Description = sprintf("Potentially valuable research intersection not explored"),
      Evidence = sprintf("%d publications combining these topics", rare_combos$Count[i])
    ))
  }
}

results_gaps$thematic_gaps <- thematic_gaps

cat(sprintf("  ✓ Identified %d thematic gaps\n", nrow(thematic_gaps)))

# ==============================================================================
# 3. Methodological Gap Analysis
# ==============================================================================

cat("\n3. Analyzing methodological gaps...\n")

methodological_gaps <- data.frame(
  Gap_Type = character(),
  Method = character(),
  Description = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Identify research methods from keywords and abstracts
methods_keywords <- c("Survey", "Experiment", "Case Study", "Systematic Review",
                     "Meta-Analysis", "Ethnography", "Grounded Theory",
                     "Design Science", "Action Research", "Longitudinal",
                     "Qualitative", "Quantitative", "Mixed Methods")

method_counts <- sapply(methods_keywords, function(method) {
  sum(grepl(method, M_clean$DE, ignore.case = TRUE) |
      grepl(method, M_clean$AB, ignore.case = TRUE))
})

# Gap 1: Underutilized research methods
rare_methods <- names(method_counts[method_counts < 3])

if (length(rare_methods) > 0) {
  for (method in head(rare_methods, 5)) {
    methodological_gaps <- rbind(methodological_gaps, data.frame(
      Gap_Type = "Underutilized Research Method",
      Method = method,
      Description = sprintf("%s approach rarely used in this domain", method),
      Evidence = sprintf("Only %d publications", method_counts[method])
    ))
  }
}

# Gap 2: Comparison of traditional vs AI methods
trad_methods <- sum(M_clean$TIME_PERIOD == "Traditional" & !M_clean$IS_AI_RELATED)
ai_methods_recent <- sum(M_clean$TIME_PERIOD == "AI Era" & M_clean$IS_AI_RELATED)

if (trad_methods > 5 && ai_methods_recent > 5) {
  methodological_gaps <- rbind(methodological_gaps, data.frame(
    Gap_Type = "Method Comparison Gap",
    Method = "Traditional vs AI-based Assessment",
    Description = "Direct comparisons between traditional and AI methods needed",
    Evidence = sprintf("%d traditional vs %d AI-based studies exist but few comparisons",
                      trad_methods, ai_methods_recent)
  ))
}

# Gap 3: Longitudinal studies
longitudinal_count <- sum(grepl("longitudinal", M_clean$AB, ignore.case = TRUE) |
                         grepl("longitudinal", M_clean$TI, ignore.case = TRUE))

if (longitudinal_count < 3) {
  methodological_gaps <- rbind(methodological_gaps, data.frame(
    Gap_Type = "Temporal Dimension Missing",
    Method = "Longitudinal Studies",
    Description = "Long-term impacts of automated assessment poorly understood",
    Evidence = sprintf("Only %d longitudinal studies identified", longitudinal_count)
  ))
}

results_gaps$methodological_gaps <- methodological_gaps

cat(sprintf("  ✓ Identified %d methodological gaps\n", nrow(methodological_gaps)))

# ==============================================================================
# 4. Geographic Gap Analysis
# ==============================================================================

cat("\n4. Analyzing geographic gaps...\n")

geographic_gaps <- data.frame(
  Gap_Type = character(),
  Region = character(),
  Description = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Analyze country data if available
if ("AU_CO" %in% colnames(M_clean) && !all(is.na(M_clean$AU_CO))) {
  all_countries <- unlist(strsplit(M_clean$AU_CO, ";"))
  all_countries <- trimws(all_countries)
  all_countries <- all_countries[all_countries != "" & !is.na(all_countries)]

  country_freq <- as.data.frame(table(all_countries))
  colnames(country_freq) <- c("Country", "Documents")
  country_freq <- country_freq %>% arrange(desc(Documents))

  # Gap 1: Geographic concentration
  top_5_pct <- sum(head(country_freq$Documents, 5)) / nrow(M_clean) * 100

  if (top_5_pct > 60) {
    geographic_gaps <- rbind(geographic_gaps, data.frame(
      Gap_Type = "Geographic Concentration",
      Region = "Global South Underrepresented",
      Description = "Research heavily concentrated in few countries",
      Evidence = sprintf("Top 5 countries produce %.0f%% of research", top_5_pct)
    ))
  }

  # Gap 2: Missing regions
  regions <- c("Africa", "Latin America", "Middle East", "Southeast Asia")
  for (region in regions) {
    # Approximate check based on country names (simplified)
    region_count <- sum(grepl(region, M_clean$AU_CO, ignore.case = TRUE))
    if (region_count < 5) {
      geographic_gaps <- rbind(geographic_gaps, data.frame(
        Gap_Type = "Regional Underrepresentation",
        Region = region,
        Description = sprintf("Limited research from %s region", region),
        Evidence = sprintf("<%d publications from this region", region_count)
      ))
    }
  }
} else {
  geographic_gaps <- rbind(geographic_gaps, data.frame(
    Gap_Type = "Data Limitation",
    Region = "Unknown",
    Description = "Country data not available for geographic analysis",
    Evidence = "AU_CO field missing or empty"
  ))
}

results_gaps$geographic_gaps <- geographic_gaps

cat(sprintf("  ✓ Identified %d geographic gaps\n", nrow(geographic_gaps)))

# ==============================================================================
# 5. Source Gap Analysis
# ==============================================================================

cat("\n5. Analyzing source gaps...\n")

source_gaps <- data.frame(
  Gap_Type = character(),
  Source = character(),
  Description = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Analyze publication sources
source_stats <- M_clean %>%
  filter(!is.na(SO) & SO != "") %>%
  group_by(SO, TIME_PERIOD) %>%
  summarise(n = n(), .groups = "drop")

# Gap 1: Sources with declining publications
source_trend <- source_stats %>%
  group_by(SO) %>%
  summarise(
    trad_count = sum(n[TIME_PERIOD == "Traditional"]),
    ai_count = sum(n[TIME_PERIOD == "AI Era"])
  ) %>%
  filter(trad_count > 0 & ai_count == 0)

if (nrow(source_trend) > 0) {
  for (i in 1:min(3, nrow(source_trend))) {
    source_gaps <- rbind(source_gaps, data.frame(
      Gap_Type = "Source Declining",
      Source = source_trend$SO[i],
      Description = "Venue active in traditional period but not in AI era",
      Evidence = sprintf("%d traditional pubs, 0 AI era", source_trend$trad_count[i])
    ))
  }
}

# Gap 2: Journals vs Conferences balance
doc_type_dist <- table(M_clean$DT)
conf_pct <- (doc_type_dist["CONFERENCE PAPER"] / nrow(M_clean) * 100)
article_pct <- (doc_type_dist["ARTICLE"] / nrow(M_clean) * 100)

if (!is.na(conf_pct) && !is.na(article_pct)) {
  if (abs(conf_pct - article_pct) > 40) {
    dominant <- ifelse(conf_pct > article_pct, "Conferences", "Journals")
    source_gaps <- rbind(source_gaps, data.frame(
      Gap_Type = "Publication Type Imbalance",
      Source = dominant,
      Description = sprintf("Heavy bias toward %s publications", tolower(dominant)),
      Evidence = sprintf("%.0f%% conferences vs %.0f%% journals", conf_pct, article_pct)
    ))
  }
}

results_gaps$source_gaps <- source_gaps

cat(sprintf("  ✓ Identified %d source gaps\n", nrow(source_gaps)))

# ==============================================================================
# 6. Impact Gap Analysis
# ==============================================================================

cat("\n6. Analyzing impact gaps...\n")

impact_gaps <- data.frame(
  Gap_Type = character(),
  Topic = character(),
  Description = character(),
  Evidence = character(),
  stringsAsFactors = FALSE
)

# Gap 1: High-citation topics with few recent publications
keyword_impact <- M_clean %>%
  mutate(keywords_list = strsplit(DE, ";")) %>%
  unnest(keywords_list) %>%
  mutate(keywords_list = trimws(keywords_list)) %>%
  filter(keywords_list != "" & !is.na(keywords_list)) %>%
  group_by(keywords_list) %>%
  summarise(
    n_docs = n(),
    total_citations = sum(TC, na.rm = TRUE),
    avg_citations = mean(TC, na.rm = TRUE),
    recent_docs = sum(PY >= 2023)
  ) %>%
  filter(n_docs >= 3) %>%
  arrange(desc(avg_citations))

high_impact_low_recent <- keyword_impact %>%
  filter(avg_citations > median(keyword_impact$avg_citations) & recent_docs <= 1)

if (nrow(high_impact_low_recent) > 0) {
  for (i in 1:min(5, nrow(high_impact_low_recent))) {
    impact_gaps <- rbind(impact_gaps, data.frame(
      Gap_Type = "High-Impact Topic Underexplored Recently",
      Topic = high_impact_low_recent$keywords_list[i],
      Description = "Important topic with high citations but limited recent work",
      Evidence = sprintf("%.0f avg citations, %d total docs, %d recent",
                        high_impact_low_recent$avg_citations[i],
                        high_impact_low_recent$n_docs[i],
                        high_impact_low_recent$recent_docs[i])
    ))
  }
}

# Gap 2: Low-citation topics with high volume (quality gap)
low_impact_high_volume <- keyword_impact %>%
  filter(n_docs >= 5 & avg_citations < 5)

if (nrow(low_impact_high_volume) > 0) {
  for (i in 1:min(3, nrow(low_impact_high_volume))) {
    impact_gaps <- rbind(impact_gaps, data.frame(
      Gap_Type = "Quality Gap - Low Impact Despite Volume",
      Topic = low_impact_high_volume$keywords_list[i],
      Description = "Many publications but low citation impact suggests quality issues",
      Evidence = sprintf("%d docs, %.1f avg citations",
                        low_impact_high_volume$n_docs[i],
                        low_impact_high_volume$avg_citations[i])
    ))
  }
}

results_gaps$impact_gaps <- impact_gaps

cat(sprintf("  ✓ Identified %d impact gaps\n", nrow(impact_gaps)))

# ==============================================================================
# 7. Generate Future Research Recommendations
# ==============================================================================

cat("\n7. Generating future research recommendations...\n")

recommendations <- data.frame(
  Priority = character(),
  Recommendation = character(),
  Rationale = character(),
  Expected_Impact = character(),
  stringsAsFactors = FALSE
)

# Recommendation 1: LLM + Traditional method integration
recommendations <- rbind(recommendations, data.frame(
  Priority = "High",
  Recommendation = "Integrate LLMs with traditional automated assessment methods",
  Rationale = "ChatGPT and LLMs emerging rapidly but few studies compare or integrate with existing methods",
  Expected_Impact = "Improved assessment accuracy, better feedback quality, hybrid approaches"
))

# Recommendation 2: Longitudinal studies
recommendations <- rbind(recommendations, data.frame(
  Priority = "High",
  Recommendation = "Conduct longitudinal studies on AI-based assessment impact",
  Rationale = sprintf("%d longitudinal studies - need long-term data on learning outcomes",
                     longitudinal_count),
  Expected_Impact = "Understanding of sustained effects on student learning and skill development"
))

# Recommendation 3: Address geographic gaps
if (nrow(geographic_gaps) > 0) {
  recommendations <- rbind(recommendations, data.frame(
    Priority = "Medium",
    Recommendation = "Expand research to underrepresented regions (Global South)",
    Rationale = "Research concentrated in few countries - cultural and linguistic diversity needed",
    Expected_Impact = "More generalizable findings, culturally-appropriate assessment methods"
  ))
}

# Recommendation 4: Ethical and pedagogical challenges
if (sum(grepl("ethic", M_clean$DE, ignore.case = TRUE)) < 5) {
  recommendations <- rbind(recommendations, data.frame(
    Priority = "High",
    Recommendation = "Investigate ethical implications of AI-based automated assessment",
    Rationale = "Rapid AI/LLM adoption but limited ethical analysis in dataset",
    Expected_Impact = "Responsible AI use, fairness, transparency, academic integrity guidelines"
  ))
}

# Recommendation 5: Comparative studies
recommendations <- rbind(recommendations, data.frame(
  Priority = "High",
  Recommendation = "Direct comparisons: AI-based vs traditional assessment methods",
  Rationale = "Both paradigms exist but few rigorous comparative evaluations",
  Expected_Impact = "Evidence-based guidance on when to use each approach"
))

# Recommendation 6: Underexplored AI applications
if (nrow(thematic_gaps %>% filter(Gap_Type == "Emerging AI Topic - Underexplored")) > 0) {
  underexp <- thematic_gaps %>%
    filter(Gap_Type == "Emerging AI Topic - Underexplored") %>%
    head(1)

  recommendations <- rbind(recommendations, data.frame(
    Priority = "Medium",
    Recommendation = sprintf("Explore %s applications in programming assessment", underexp$Topic[1]),
    Rationale = sprintf("Limited research despite potential relevance (%s)", underexp$Evidence[1]),
    Expected_Impact = "Novel assessment approaches, improved automation capabilities"
  ))
}

# Recommendation 7: Missing topic combinations
if (nrow(rare_combos) > 0) {
  top_combo <- rare_combos[1,]
  recommendations <- rbind(recommendations, data.frame(
    Priority = "Medium",
    Recommendation = sprintf("Investigate %s + %s intersection",
                            top_combo$Topic1, top_combo$Topic2),
    Rationale = sprintf("Potentially valuable combination not yet explored (%d publications)",
                       top_combo$Count),
    Expected_Impact = "Interdisciplinary insights, novel research directions"
  ))
}

# Recommendation 8: Methodological diversity
recommendations <- rbind(recommendations, data.frame(
  Priority = "Medium",
  Recommendation = "Apply mixed-methods and qualitative approaches",
  Rationale = sprintf("Quantitative dominance - need rich contextual understanding"),
  Expected_Impact = "Deeper insights into student experiences, learning processes"
))

results_gaps$future_recommendations <- recommendations

cat(sprintf("  ✓ Generated %d research recommendations\n", nrow(recommendations)))

# ==============================================================================
# 8. Create Summary of All Gaps
# ==============================================================================

cat("\n8. Creating comprehensive gap summary...\n")

gaps_summary <- data.frame(
  Category = c("Temporal", "Thematic", "Methodological", "Geographic", "Source", "Impact"),
  Gaps_Identified = c(
    nrow(temporal_gaps),
    nrow(thematic_gaps),
    nrow(methodological_gaps),
    nrow(geographic_gaps),
    nrow(source_gaps),
    nrow(impact_gaps)
  ),
  Key_Finding = c(
    ifelse(nrow(temporal_gaps) > 0, temporal_gaps$Gap_Type[1], "No major gaps"),
    ifelse(nrow(thematic_gaps) > 0, thematic_gaps$Gap_Type[1], "No major gaps"),
    ifelse(nrow(methodological_gaps) > 0, methodological_gaps$Gap_Type[1], "No major gaps"),
    ifelse(nrow(geographic_gaps) > 0, geographic_gaps$Gap_Type[1], "No major gaps"),
    ifelse(nrow(source_gaps) > 0, source_gaps$Gap_Type[1], "No major gaps"),
    ifelse(nrow(impact_gaps) > 0, impact_gaps$Gap_Type[1], "No major gaps")
  )
)

results_gaps$gaps_summary <- gaps_summary

cat("\nGap Analysis Summary:\n")
print(gaps_summary)

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving research gap analysis results...\n")

tables_dir <- here(config$output$tables_dir)

# Save all results
saveRDS(results_gaps, file = here(tables_dir, "research_gaps.rds"))

# Export individual gap tables
write.csv(temporal_gaps,
          file = here(tables_dir, "research_gaps_temporal.csv"),
          row.names = FALSE)

write.csv(thematic_gaps,
          file = here(tables_dir, "research_gaps_thematic.csv"),
          row.names = FALSE)

write.csv(methodological_gaps,
          file = here(tables_dir, "research_gaps_methodological.csv"),
          row.names = FALSE)

write.csv(geographic_gaps,
          file = here(tables_dir, "research_gaps_geographic.csv"),
          row.names = FALSE)

write.csv(source_gaps,
          file = here(tables_dir, "research_gaps_source.csv"),
          row.names = FALSE)

write.csv(impact_gaps,
          file = here(tables_dir, "research_gaps_impact.csv"),
          row.names = FALSE)

write.csv(gaps_summary,
          file = here(tables_dir, "research_gaps_summary.csv"),
          row.names = FALSE)

write.csv(recommendations,
          file = here(tables_dir, "future_research_recommendations.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", tables_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("RESEARCH GAP ANALYSIS COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Total gaps identified: %d\n",
            sum(gaps_summary$Gaps_Identified)))
cat(sprintf("  • Temporal gaps: %d\n", nrow(temporal_gaps)))
cat(sprintf("  • Thematic gaps: %d\n", nrow(thematic_gaps)))
cat(sprintf("  • Methodological gaps: %d\n", nrow(methodological_gaps)))
cat(sprintf("  • Geographic gaps: %d\n", nrow(geographic_gaps)))
cat(sprintf("  • Source gaps: %d\n", nrow(source_gaps)))
cat(sprintf("  • Impact gaps: %d\n", nrow(impact_gaps)))
cat(sprintf("\n✓ Future research recommendations: %d\n", nrow(recommendations)))
cat(sprintf("\nKey insight: %s\n", gaps_summary$Key_Finding[1]))
cat("\nNext: Create R/13_report_generation.R\n")
cat("================================================================================\n\n")

# Clean up
rm(temporal_analysis, temporal_gaps, all_keywords, keyword_freq, thematic_gaps,
   methodological_gaps, geographic_gaps, source_gaps, impact_gaps,
   keyword_impact, recommendations, gaps_summary, tables_dir)
if (exists("traditional_kw")) rm(traditional_kw, ai_era_kw, trad_freq, ai_freq,
                                  common_kw, declining, declining_topics)
if (exists("all_countries")) rm(all_countries, country_freq)
if (exists("source_stats")) rm(source_stats, source_trend)
if (exists("low_pub_years")) rm(low_pub_years)
if (exists("missing_years")) rm(missing_years, all_years, pub_years)

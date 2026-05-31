# ==============================================================================
# Visualization Module
# ==============================================================================
# Purpose: Generate all plots and visualizations from analysis results
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("VISUALIZATION GENERATION\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(ggplot2)
  library(ggrepel)
  library(plotly)
  library(patchwork)
  library(RColorBrewer)
  library(viridis)
  library(igraph)
  library(visNetwork)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))
source(here("R", "utils", "plotting_helpers.R"))

# Create figures directory
figures_dir <- here(config$output$figures_dir)
if (!dir.exists(figures_dir)) {
  dir.create(figures_dir, recursive = TRUE)
}

# Set default theme
theme_set(theme_minimal(base_size = config$viz$base_size))

# Track plot count
plot_count <- 0

# Helper function to save plots
save_plot <- function(plot_obj, filename, width = config$viz$width, height = config$viz$height) {
  for (fmt in config$viz$formats) {
    filepath <- here(figures_dir, paste0(filename, ".", fmt))
    if (fmt == "png") {
      ggsave(filepath, plot_obj, width = width, height = height, dpi = config$viz$dpi)
    } else {
      ggsave(filepath, plot_obj, width = width, height = height)
    }
  }
  plot_count <<- plot_count + 1
  cat(sprintf("  ✓ Saved: %s\n", filename))
  return(plot_obj)
}

# ==============================================================================
# 1. Annual Production
# ==============================================================================

cat("\n1. Creating annual production visualizations...\n")

# Load descriptive stats
desc_stats <- readRDS(here(config$output$tables_dir, "descriptive_stats.rds"))

# Annual production plot
p1 <- ggplot(desc_stats$annual_production, aes(x = PY, y = n_documents)) +
  geom_line(color = "steelblue", size = 1.2) +
  geom_point(color = "steelblue", size = 3) +
  labs(
    title = get_label("annual_production"),
    x = get_label("year"),
    y = get_label("documents")
  ) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

save_plot(p1, "01_annual_production")

# Cumulative production
p2 <- ggplot(desc_stats$annual_production, aes(x = PY, y = cumulative)) +
  geom_area(fill = "steelblue", alpha = 0.6) +
  geom_line(color = "steelblue", size = 1) +
  labs(
    title = get_label("cumulative_production"),
    x = get_label("year"),
    y = get_label("cumulative_documents")
  )

save_plot(p2, "02_cumulative_production")

# ==============================================================================
# 2. Time Period Analysis
# ==============================================================================

cat("\n2. Creating time period visualizations...\n")

# Documents by period
p3 <- ggplot(desc_stats$period_stats, aes(x = reorder(TIME_PERIOD, -n_documents), y = n_documents, fill = TIME_PERIOD)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = n_documents), vjust = -0.5) +
  scale_fill_brewer(palette = config$viz$palette_main) +
  labs(
    title = get_label("documents_by_period"),
    x = get_label("time_period"),
    y = get_label("documents")
  ) +
  theme(legend.position = "none")

save_plot(p3, "03_documents_by_period")

# ==============================================================================
# 3. Document Types
# ==============================================================================

cat("\n3. Creating document type visualizations...\n")

# Document type distribution
p4 <- ggplot(desc_stats$doc_type_stats, aes(x = "", y = n, fill = DT)) +
  geom_bar(stat = "identity", width = 1) +
  coord_polar("y") +
  scale_fill_brewer(palette = config$viz$palette_main) +
  labs(title = get_label("document_types"), fill = get_label("type")) +
  theme_void() +
  theme(legend.position = "right")

save_plot(p4, "04_document_types_pie")

# ==============================================================================
# 4. Top Authors
# ==============================================================================

cat("\n4. Creating author visualizations...\n")

# Load author stats
author_stats <- readRDS(here(config$output$tables_dir, "author_analysis.rds"))

# Top productive authors
p5 <- ggplot(head(author_stats$author_productivity, 15),
             aes(x = reorder(Author, n_documents), y = n_documents)) +
  geom_bar(stat = "identity", fill = "steelblue") +
  geom_text(aes(label = n_documents), hjust = -0.2, size = 3) +
  coord_flip() +
  labs(
    title = get_label("top_authors"),
    x = get_label("author"),
    y = get_label("documents")
  )

save_plot(p5, "05_top_authors_productivity")

# Author citations
if (!is.null(author_stats$author_citations)) {
  p6 <- ggplot(head(author_stats$author_citations, 15),
               aes(x = reorder(Author, total_citations), y = total_citations)) +
    geom_bar(stat = "identity", fill = "coral") +
    coord_flip() +
    labs(
      title = get_label("top_cited_authors"),
      x = get_label("author"),
      y = get_label("total_citations")
    )

  save_plot(p6, "06_top_cited_authors")
}

# ==============================================================================
# 5. Keywords
# ==============================================================================

cat("\n5. Creating keyword visualizations...\n")

# Load thematic stats
thematic_stats <- readRDS(here(config$output$tables_dir, "thematic_analysis.rds"))

# Top keywords
p7 <- ggplot(head(thematic_stats$keyword_freq_de, 20),
             aes(x = reorder(Keyword, Frequency), y = Frequency)) +
  geom_bar(stat = "identity", fill = "darkgreen") +
  coord_flip() +
  labs(
    title = get_label("top_keywords"),
    x = get_label("keyword"),
    y = get_label("frequency")
  )

save_plot(p7, "07_top_keywords")

# ==============================================================================
# 6. AI/LLM Trends
# ==============================================================================

cat("\n6. Creating AI/LLM trend visualizations...\n")

# AI prevalence by period
p8 <- ggplot(thematic_stats$ai_by_period,
             aes(x = TIME_PERIOD, y = pct_ai, fill = TIME_PERIOD)) +
  geom_bar(stat = "identity") +
  geom_text(aes(label = sprintf("%.1f%%", pct_ai)), vjust = -0.5) +
  scale_fill_brewer(palette = config$viz$palette_main) +
  labs(
    title = get_label("ai_prevalence"),
    x = get_label("time_period"),
    y = get_label("percentage_ai")
  ) +
  theme(legend.position = "none")

save_plot(p8, "08_ai_prevalence_by_period")

# Emerging topics
if (!is.null(thematic_stats$emerging_topics) && nrow(thematic_stats$emerging_topics) > 0) {
  p9 <- ggplot(head(thematic_stats$emerging_topics, 15),
               aes(x = reorder(Keyword, Growth), y = Growth)) +
    geom_bar(stat = "identity", fill = "orange") +
    coord_flip() +
    labs(
      title = get_label("emerging_topics"),
      x = get_label("keyword"),
      y = get_label("growth_rate")
    )

  save_plot(p9, "09_emerging_topics")
}

# ==============================================================================
# 7. Sources
# ==============================================================================

cat("\n7. Creating source visualizations...\n")

# Load source stats
source_stats <- readRDS(here(config$output$tables_dir, "source_analysis.rds"))

# Top sources
p10 <- ggplot(head(source_stats$source_stats, 15),
              aes(x = reorder(SO, n_documents), y = n_documents)) +
  geom_bar(stat = "identity", fill = "purple") +
  coord_flip() +
  labs(
    title = get_label("top_sources"),
    x = get_label("source"),
    y = get_label("documents")
  )

save_plot(p10, "10_top_sources")

# Bradford zones
if (!is.null(source_stats$bradford_summary)) {
  p11 <- ggplot(source_stats$bradford_summary,
                aes(x = bradford_zone, y = n_documents, fill = bradford_zone)) +
    geom_bar(stat = "identity") +
    geom_text(aes(label = n_documents), vjust = -0.5) +
    scale_fill_brewer(palette = "Set2") +
    labs(
      title = get_label("bradford_zones"),
      x = get_label("zone"),
      y = get_label("documents")
    ) +
    theme(legend.position = "none")

  save_plot(p11, "11_bradford_zones")
}

# ==============================================================================
# 8. Citations
# ==============================================================================

cat("\n8. Creating citation visualizations...\n")

# Load impact stats
impact_stats <- readRDS(here(config$output$tables_dir, "impact_analysis.rds"))

# Citation trends
p12 <- ggplot(impact_stats$citation_trends,
              aes(x = PY, y = avg_citations)) +
  geom_line(color = "red", size = 1.2) +
  geom_point(color = "red", size = 3) +
  labs(
    title = get_label("citation_trends"),
    x = get_label("year"),
    y = get_label("avg_citations")
  )

save_plot(p12, "12_citation_trends")

# Impact by period
p13 <- ggplot(impact_stats$impact_by_period,
              aes(x = TIME_PERIOD, y = avg_citations_per_year, fill = TIME_PERIOD)) +
  geom_bar(stat = "identity") +
  scale_fill_brewer(palette = config$viz$palette_main) +
  labs(
    title = get_label("impact_by_period"),
    x = get_label("time_period"),
    y = get_label("avg_citations_per_year")
  ) +
  theme(legend.position = "none")

save_plot(p13, "13_impact_by_period")

# ==============================================================================
# 9. Network Visualizations
# ==============================================================================

cat("\n9. Creating network visualizations...\n")

# Load network data
network_dir <- here(config$output$networks_dir)

# Keyword network
if (file.exists(here(network_dir, "keyword_network.rds"))) {
  kw_net <- readRDS(here(network_dir, "keyword_network.rds"))

  if (!is.null(kw_net$graph)) {
    # Create network plot
    png(here(figures_dir, "14_keyword_network.png"),
        width = config$viz$width * config$viz$dpi,
        height = config$viz$height * config$viz$dpi,
        res = config$viz$dpi)

    plot(kw_net$graph,
         vertex.size = degree(kw_net$graph) * 2,
         vertex.label.cex = 0.7,
         vertex.color = "lightblue",
         edge.width = 0.5,
         layout = layout_with_fr,
         main = get_label("keyword_network"))

    dev.off()
    plot_count <- plot_count + 1
    cat("  ✓ Saved: 14_keyword_network\n")
  }
}

# Author network
if (file.exists(here(network_dir, "author_network.rds"))) {
  auth_net <- readRDS(here(network_dir, "author_network.rds"))

  if (!is.null(auth_net$graph)) {
    png(here(figures_dir, "15_author_network.png"),
        width = config$viz$width * config$viz$dpi,
        height = config$viz$height * config$viz$dpi,
        res = config$viz$dpi)

    plot(auth_net$graph,
         vertex.size = degree(auth_net$graph) * 3,
         vertex.label.cex = 0.6,
         vertex.color = "lightgreen",
         edge.width = 0.5,
         layout = layout_with_fr,
         main = get_label("author_network"))

    dev.off()
    plot_count <- plot_count + 1
    cat("  ✓ Saved: 15_author_network\n")
  }
}

# ==============================================================================
# 10. Three Fields Plot
# ==============================================================================

cat("\n10. Creating three fields plot...\n")

tryCatch({
  # Create three fields plot (Authors - Keywords - Sources)
  three_plot <- threeFieldsPlot(M_clean,
                                fields = c("AU", "DE", "SO"),
                                n = c(10, 10, 10))

  # bibliometrix creates the plot directly, save current device
  dev.copy(png,
           here(figures_dir, "16_three_fields_plot.png"),
           width = config$viz$width_wide * config$viz$dpi,
           height = config$viz$height_wide * config$viz$dpi,
           res = config$viz$dpi)
  dev.off()
  plot_count <- plot_count + 1
  cat("  ✓ Saved: 16_three_fields_plot\n")

}, error = function(e) {
  cat("  ⚠ Three fields plot failed:", e$message, "\n")
})

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("VISUALIZATION GENERATION COMPLETE\n")
cat("================================================================================\n")
cat(sprintf("✓ Generated %d visualizations\n", plot_count))
cat(sprintf("✓ Saved to: %s\n", config$output$figures_dir))
cat("\nVisualization types created:\n")
cat("  • Time series plots (annual production, trends)\n")
cat("  • Distribution charts (periods, types, sources)\n")
cat("  • Rankings (authors, keywords, sources, citations)\n")
cat("  • Network diagrams (keywords, authors)\n")
cat("  • Thematic analysis (AI trends, emerging topics)\n")
cat("\nNext: Run R/11_comparative_analysis.R\n")
cat("================================================================================\n\n")

# Clean up
rm(figures_dir, plot_count, desc_stats, author_stats, thematic_stats,
   source_stats, impact_stats, network_dir)
if (exists("p1")) rm(list = ls(pattern = "^p[0-9]+$"))
if (exists("kw_net")) rm(kw_net)
if (exists("auth_net")) rm(auth_net)
if (exists("three_plot")) rm(three_plot)

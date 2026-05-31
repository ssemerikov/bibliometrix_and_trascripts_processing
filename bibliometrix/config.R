# ==============================================================================
# Configuration File
# ==============================================================================
# Purpose: Centralized configuration for bibliometric analysis
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

# ==============================================================================
# Data Configuration
# ==============================================================================
config <- list()

# Data file path (relative to project root)
config$data <- list(
  file = "data/raw/scopus_export_Dec 2-2025_9c781ae5-110b-4ab5-91ab-639c65214d71.csv",
  dbsource = "scopus",
  format = "csv"
)

# ==============================================================================
# Time Period Definitions
# ==============================================================================
config$time_periods <- list(
  traditional = c(2008, 2020),   # Traditional methods era
  transition = c(2021, 2022),    # COVID transition period
  ai_era = c(2023, 2025),        # AI/LLM era
  all = c(2008, 2025)            # Complete range
)

# ==============================================================================
# Analysis Parameters
# ==============================================================================

# Top-N values for tables and rankings
config$top_n <- list(
  authors = 10,              # Top authors to display
  authors_extended = 20,     # Extended author lists
  institutions = 20,         # Top institutions
  keywords = 20,             # Top keywords
  keywords_extended = 50,    # Extended keyword analysis
  sources = 20,              # Top journals/conferences
  countries = 15,            # Top countries
  documents = 10             # Top cited documents
)

# Network analysis parameters
config$network <- list(
  n_nodes = 30,              # Number of nodes to display in networks
  layout = "fruchterman",    # Network layout algorithm (fruchterman, kamada, circle)
  label_size = 0.7,          # Label size in network plots
  edge_size = 5,             # Edge thickness
  min_edge_weight = 2,       # Minimum edge weight to display
  remove_isolates = TRUE,    # Remove isolated nodes
  remove_multiple = FALSE,   # Keep multiple edges
  cluster_algorithm = "louvain"  # Community detection algorithm
)

# Thematic map parameters
config$thematic <- list(
  n_keywords = 250,          # Number of keywords to analyze
  min_freq = 3,              # Minimum keyword frequency
  n_labels = 5,              # Number of labels per quadrant
  stemming = FALSE,          # Keep full Ukrainian words (don't stem)
  size = 0.7,                # Label size
  n_clusters = 5             # Number of conceptual clusters
)

# AI/LLM keyword filter
config$ai_keywords <- c(
  "large language model", "llm", "gpt", "chatgpt", "gpt-4", "gpt-3",
  "generative ai", "generative artificial intelligence",
  "artificial intelligence", "ai", "machine learning", "ml",
  "deep learning", "neural network", "natural language processing", "nlp",
  "automated assessment", "automated grading", "automated feedback",
  "code generation", "program synthesis", "copilot", "codewhisperer"
)

# ==============================================================================
# Visualization Settings
# ==============================================================================
config$viz <- list(
  # Output dimensions
  width = 10,                # Plot width in inches
  height = 8,                # Plot height in inches
  width_wide = 14,           # Wide plot width
  height_wide = 6,           # Wide plot height
  dpi = 300,                 # Resolution for PNG export

  # Output formats
  formats = c("png", "svg"), # Save plots in these formats

  # Color palettes (RColorBrewer)
  palette_main = "Set2",     # Main color palette
  palette_sequential = "Blues",  # Sequential palette
  palette_diverging = "RdYlBu",  # Diverging palette

  # Theme settings
  base_size = 12,            # Base font size
  title_size = 14,           # Title font size
  axis_title_size = 12,      # Axis title size
  legend_position = "bottom", # Legend position

  # Font family (Cyrillic support)
  font_family = "sans"       # Use system default with UTF-8
)

# ==============================================================================
# Output Configuration
# ==============================================================================
config$output <- list(
  figures_dir = "output/figures",
  tables_dir = "output/tables",
  networks_dir = "output/networks",
  reports_dir = "output/reports",
  cache_dir = "cache"
)

# ==============================================================================
# Report Configuration
# ==============================================================================
config$report <- list(
  title = "Бібліометричний аналіз досліджень з автоматизованого оцінювання програмування",
  subtitle = "Аналіз 105 публікацій (2008-2025)",
  author = "Аналіз виконано з використанням bibliometrix",

  # Report options
  toc = TRUE,                # Include table of contents
  toc_depth = 3,             # TOC depth
  toc_float = TRUE,          # Floating TOC
  code_folding = "hide",     # Hide code by default
  theme = "flatly",          # HTML theme
  highlight = "tango",       # Code highlighting
  df_print = "paged"         # Data frame printing style
)

# ==============================================================================
# Shiny App Configuration
# ==============================================================================
config$shiny <- list(
  title = "Бібліометричний аналіз",
  theme = "flatly",
  port = 3838,
  host = "0.0.0.0"
)

# ==============================================================================
# System Configuration
# ==============================================================================
config$system <- list(
  encoding = "UTF-8",
  locale = "en_US.UTF-8",
  language = "uk",           # Ukrainian
  seed = 42,                 # Random seed for reproducibility
  parallel_cores = 4         # Number of cores for parallel processing
)

# ==============================================================================
# Validation Parameters
# ==============================================================================
config$validation <- list(
  expected_docs = 105,       # Expected number of documents
  year_min = 2008,           # Minimum year
  year_max = 2025,           # Maximum year
  required_fields = c("AU", "TI", "PY", "SO")  # Required bibliometric fields
)

# ==============================================================================
# Helper Functions
# ==============================================================================

# Get path to data file
get_data_path <- function() {
  here::here(config$data$file)
}

# Get path to output directory
get_output_path <- function(type = "figures") {
  dir_path <- switch(type,
    "figures" = config$output$figures_dir,
    "tables" = config$output$tables_dir,
    "networks" = config$output$networks_dir,
    "reports" = config$output$reports_dir,
    "cache" = config$output$cache_dir,
    stop("Unknown output type")
  )
  here::here(dir_path)
}

# Create output directories if they don't exist
create_output_dirs <- function() {
  dirs <- c(
    config$output$figures_dir,
    config$output$tables_dir,
    config$output$networks_dir,
    config$output$reports_dir,
    config$output$cache_dir
  )

  for (dir in dirs) {
    dir_path <- here::here(dir)
    if (!dir.exists(dir_path)) {
      dir.create(dir_path, recursive = TRUE)
      cat(sprintf("Created directory: %s\n", dir_path))
    }
  }
}

# Print configuration summary
print_config <- function() {
  cat("================================================================================\n")
  cat("Configuration Summary\n")
  cat("================================================================================\n")
  cat(sprintf("Data file: %s\n", config$data$file))
  cat(sprintf("Time periods: %d-%d (Traditional), %d-%d (Transition), %d-%d (AI Era)\n",
              config$time_periods$traditional[1], config$time_periods$traditional[2],
              config$time_periods$transition[1], config$time_periods$transition[2],
              config$time_periods$ai_era[1], config$time_periods$ai_era[2]))
  cat(sprintf("Top N authors: %d, institutions: %d, keywords: %d\n",
              config$top_n$authors, config$top_n$institutions, config$top_n$keywords))
  cat(sprintf("Network nodes: %d, layout: %s\n",
              config$network$n_nodes, config$network$layout))
  cat(sprintf("Visualization: %dx%d inches, %d DPI, formats: %s\n",
              config$viz$width, config$viz$height, config$viz$dpi,
              paste(config$viz$formats, collapse = ", ")))
  cat(sprintf("Color palette: %s\n", config$viz$palette_main))
  cat(sprintf("Language: %s, Encoding: %s\n",
              config$system$language, config$system$encoding))
  cat("================================================================================\n")
}

# ==============================================================================
# Initialize Configuration
# ==============================================================================

# Set system options
options(encoding = config$system$encoding)
Sys.setlocale("LC_ALL", config$system$locale)
set.seed(config$system$seed)

# Export config to global environment
cat("✓ Configuration loaded successfully\n")

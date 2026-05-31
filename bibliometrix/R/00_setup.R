# ==============================================================================
# Package Installation and Setup
# ==============================================================================
# Purpose: Install all required R packages for bibliometric analysis
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

cat("================================================================================\n")
cat("Bibliometric Analysis System - Package Setup\n")
cat("================================================================================\n\n")

# Set up user library for package installation
user_lib <- Sys.getenv("R_LIBS_USER")
if (!dir.exists(user_lib)) {
  dir.create(user_lib, recursive = TRUE)
  cat(sprintf("Created user library: %s\n", user_lib))
}

# Add user library to library paths
.libPaths(c(user_lib, .libPaths()))
cat(sprintf("Using library path: %s\n\n", .libPaths()[1]))

# Set CRAN mirror
options(repos = c(CRAN = "https://cloud.r-project.org/"))

# Function to install packages if not already installed
install_if_missing <- function(pkg) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    cat(sprintf("Installing %s...\n", pkg))
    install.packages(pkg, dependencies = TRUE, quiet = FALSE)
    library(pkg, character.only = TRUE)
    cat(sprintf("✓ %s installed successfully\n", pkg))
  } else {
    cat(sprintf("✓ %s already installed\n", pkg))
  }
}

# ==============================================================================
# Core Packages
# ==============================================================================
cat("\n[1/7] Installing core packages...\n")
packages_core <- c(
  "bibliometrix",  # Main bibliometric analysis package
  "here",          # Project-relative paths
  "dplyr",         # Data manipulation
  "tidyr",         # Data tidying
  "stringr",       # String manipulation
  "readr"          # Fast CSV reading
)

sapply(packages_core, install_if_missing)

# ==============================================================================
# Network Analysis Packages
# ==============================================================================
cat("\n[2/7] Installing network analysis packages...\n")
packages_network <- c(
  "igraph",        # Network algorithms and metrics
  "visNetwork",    # Interactive network visualization
  "networkD3",     # D3-based network plots
  "ggraph"         # Grammar of graphics for networks
)

sapply(packages_network, install_if_missing)

# ==============================================================================
# Visualization Packages
# ==============================================================================
cat("\n[3/7] Installing visualization packages...\n")
packages_viz <- c(
  "ggplot2",       # Grammar of graphics
  "ggrepel",       # Non-overlapping labels
  "plotly",        # Interactive plots
  "patchwork",     # Combining plots
  "ggalluvial",    # Sankey/flow diagrams
  "wordcloud2",    # Word clouds
  "ggwordcloud",   # ggplot2-based word clouds
  "RColorBrewer",  # Color palettes
  "viridis",       # Perceptually uniform colors
  "circlize"       # Circular plots
)

sapply(packages_viz, install_if_missing)

# ==============================================================================
# Statistical Analysis Packages
# ==============================================================================
cat("\n[4/7] Installing statistical packages...\n")
packages_stats <- c(
  "FactoMineR",    # Multivariate analysis (MCA, CA)
  "factoextra",    # Extract and visualize factor analysis
  "cluster",       # Clustering algorithms
  "dendextend"     # Dendrogram visualization
)

sapply(packages_stats, install_if_missing)

# ==============================================================================
# Reporting Packages
# ==============================================================================
cat("\n[5/7] Installing reporting packages...\n")
packages_report <- c(
  "rmarkdown",     # R Markdown engine
  "knitr",         # Report generation
  "kableExtra",    # Enhanced tables
  "DT",            # Interactive tables
  "flextable"      # Advanced table formatting
)

sapply(packages_report, install_if_missing)

# ==============================================================================
# Shiny Packages
# ==============================================================================
cat("\n[6/7] Installing Shiny packages...\n")
packages_shiny <- c(
  "shiny",         # Web applications
  "shinydashboard", # Dashboard layout
  "shinyWidgets",  # Additional UI widgets
  "shinyjs"        # JavaScript operations
)

sapply(packages_shiny, install_if_missing)

# ==============================================================================
# Utility Packages
# ==============================================================================
cat("\n[7/7] Installing utility packages...\n")
packages_util <- c(
  "lubridate",     # Date handling
  "scales",        # Scale functions for plots
  "openxlsx"       # Excel file export
)

sapply(packages_util, install_if_missing)

# ==============================================================================
# Optional: TinyTeX for PDF generation
# ==============================================================================
cat("\n[Optional] Checking TinyTeX installation...\n")
if (!require("tinytex", quietly = TRUE)) {
  install.packages("tinytex")
  library(tinytex)
}

if (!tinytex::is_tinytex()) {
  cat("TinyTeX not found. To enable PDF report generation, run:\n")
  cat("  tinytex::install_tinytex()\n")
  cat("(This is optional - HTML reports will work without it)\n")
} else {
  cat("✓ TinyTeX already installed\n")
}

# ==============================================================================
# Configure UTF-8 Encoding for Ukrainian Support
# ==============================================================================
cat("\nConfiguring UTF-8 encoding...\n")
options(encoding = "UTF-8")
Sys.setlocale("LC_ALL", "en_US.UTF-8")

# ==============================================================================
# Verify Installation
# ==============================================================================
cat("\n================================================================================\n")
cat("Verifying package versions...\n")
cat("================================================================================\n")

key_packages <- c("bibliometrix", "igraph", "ggplot2", "shiny", "rmarkdown")
for (pkg in key_packages) {
  if (require(pkg, character.only = TRUE, quietly = TRUE)) {
    version <- as.character(packageVersion(pkg))
    cat(sprintf("✓ %-15s: %s\n", pkg, version))
  } else {
    cat(sprintf("✗ %-15s: NOT INSTALLED\n", pkg))
  }
}

# ==============================================================================
# Summary
# ==============================================================================
cat("\n================================================================================\n")
cat("Setup Complete!\n")
cat("================================================================================\n")
cat("\nAll required packages have been installed.\n")
cat("\nNext steps:\n")
cat("  1. Review config.R for analysis parameters\n")
cat("  2. Run main.R to execute the complete analysis pipeline\n")
cat("  3. Or run individual analysis scripts in R/ directory\n")
cat("\nFor more information, see README.md\n")
cat("================================================================================\n")

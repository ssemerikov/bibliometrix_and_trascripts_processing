#!/usr/bin/env Rscript
# ==============================================================================
# Master Execution Script - Bibliometric Analysis Pipeline
# ==============================================================================
# Purpose: Orchestrate complete bibliometric analysis workflow
# Author: Claude Code
# Date: 2025-12-18
# Usage: Rscript main.R
# ==============================================================================

cat("================================================================================\n")
cat("COMPREHENSIVE BIBLIOMETRIC ANALYSIS SYSTEM\n")
cat("Automated Programming Assessment Research (2008-2025)\n")
cat("================================================================================\n\n")

# ==============================================================================
# Initialize Environment
# ==============================================================================
cat("[0] Initializing environment...\n")

# Load required libraries
library(here)
library(bibliometrix)

# Set working directory to project root
setwd(here::here())

# Load configuration
source("config.R")
config$system$encoding

# Verify and create output directories
create_output_dirs()

# Print configuration summary
print_config()

# ==============================================================================
# Phase 1: Data Loading and Preprocessing
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 1: DATA LOADING AND PREPROCESSING\n")
cat("================================================================================\n\n")

cat("[1.1] Loading Scopus data...\n")
if (file.exists("R/01_data_loading.R")) {
  source("R/01_data_loading.R")
} else {
  cat("⚠  R/01_data_loading.R not found. Skipping...\n")
  cat("  To implement: Load Scopus CSV using bibliometrix::convert2df()\n")
  # Placeholder for when file doesn't exist
  M <- NULL
}

cat("\n[1.2] Preprocessing data...\n")
if (file.exists("R/02_data_preprocessing.R") && !is.null(M)) {
  source("R/02_data_preprocessing.R")
} else {
  cat("⚠  R/02_data_preprocessing.R not found or data not loaded. Skipping...\n")
}

# ==============================================================================
# Phase 2: Descriptive and Core Analyses
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 2: DESCRIPTIVE AND CORE ANALYSES\n")
cat("================================================================================\n\n")

# 2.1 Descriptive Statistics
cat("[2.1] Running descriptive analysis...\n")
if (file.exists("R/03_descriptive_stats.R") && exists("M_clean")) {
  source("R/03_descriptive_stats.R")
} else {
  cat("⚠  R/03_descriptive_stats.R not found or data not preprocessed. Skipping...\n")
}

# 2.2 Author Analysis
cat("\n[2.2] Running author analysis...\n")
if (file.exists("R/04_author_analysis.R") && exists("M_clean")) {
  source("R/04_author_analysis.R")
} else {
  cat("⚠  R/04_author_analysis.R not found. Skipping...\n")
}

# 2.3 Institutional Analysis
cat("\n[2.3] Running institutional analysis...\n")
if (file.exists("R/05_institution_analysis.R") && exists("M_clean")) {
  source("R/05_institution_analysis.R")
} else {
  cat("⚠  R/05_institution_analysis.R not found. Skipping...\n")
}

# 2.4 Thematic Analysis (CRITICAL - includes AI/LLM trends)
cat("\n[2.4] Running thematic analysis (including AI/LLM trends)...\n")
if (file.exists("R/06_thematic_analysis.R") && exists("M_clean")) {
  source("R/06_thematic_analysis.R")
} else {
  cat("⚠  R/06_thematic_analysis.R not found. This is a CRITICAL file.\n")
  cat("  To implement: Keyword analysis, thematic maps, AI/LLM filtering\n")
}

# 2.5 Impact Analysis
cat("\n[2.5] Running impact analysis...\n")
if (file.exists("R/07_impact_analysis.R") && exists("M_clean")) {
  source("R/07_impact_analysis.R")
} else {
  cat("⚠  R/07_impact_analysis.R not found. Skipping...\n")
}

# 2.6 Source Analysis
cat("\n[2.6] Running source analysis...\n")
if (file.exists("R/08_source_analysis.R") && exists("M_clean")) {
  source("R/08_source_analysis.R")
} else {
  cat("⚠  R/08_source_analysis.R not found. Skipping...\n")
}

# ==============================================================================
# Phase 3: Network and Comparative Analyses
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 3: NETWORK AND COMPARATIVE ANALYSES\n")
cat("================================================================================\n\n")

# 3.1 Network Analysis (CRITICAL - 5 network types)
cat("[3.1] Running network analysis (5 network types)...\n")
if (file.exists("R/09_network_analysis.R") && exists("M_clean")) {
  source("R/09_network_analysis.R")
} else {
  cat("⚠  R/09_network_analysis.R not found. This is a CRITICAL file.\n")
  cat("  To implement: Co-citation, coupling, collaboration, co-word networks\n")
}

# 3.2 Comparative Analysis
cat("\n[3.2] Running comparative analysis...\n")
if (file.exists("R/11_comparative_analysis.R") && exists("M_clean")) {
  source("R/11_comparative_analysis.R")
} else {
  cat("⚠  R/11_comparative_analysis.R not found. Skipping...\n")
}

# 3.3 Research Gap Analysis
cat("\n[3.3] Running research gap analysis...\n")
if (file.exists("R/12_research_gaps.R") && exists("M_clean")) {
  source("R/12_research_gaps.R")
} else {
  cat("⚠  R/12_research_gaps.R not found. Skipping...\n")
  cat("  To implement: Identify temporal, thematic, methodological, geographic gaps\n")
}

# ==============================================================================
# Phase 4: Visualization Generation
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 4: VISUALIZATION GENERATION\n")
cat("================================================================================\n\n")

cat("[4.1] Generating all visualizations...\n")
if (file.exists("R/10_visualization.R")) {
  source("R/10_visualization.R")
} else {
  cat("⚠  R/10_visualization.R not found. Skipping...\n")
  cat("  To implement: Generate 40+ plots from analysis results\n")
}

# ==============================================================================
# Phase 5: Report Generation
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 5: REPORT GENERATION\n")
cat("================================================================================\n\n")

cat("[5.1] Saving workspace...\n")
workspace_file <- here::here("output", "analysis_workspace.RData")
save.image(file = workspace_file)
cat(sprintf("✓ Workspace saved: %s\n", workspace_file))

cat("\n[5.2] Generating HTML report...\n")
if (file.exists("R/13_report_generation.R")) {
  source("R/13_report_generation.R")
} else {
  cat("⚠  R/13_report_generation.R not found.\n")
  cat("  Attempting direct report rendering...\n")
  if (file.exists("reports/main_report.Rmd")) {
    tryCatch({
      rmarkdown::render(
        input = here::here("reports", "main_report.Rmd"),
        output_format = "html_document",
        output_file = "bibliometric_analysis_UA.html",
        output_dir = here::here("output", "reports"),
        encoding = "UTF-8",
        quiet = FALSE
      )
      cat("✓ HTML report generated successfully\n")
    }, error = function(e) {
      cat(sprintf("✗ Error generating report: %s\n", e$message))
    })
  } else {
    cat("⚠  reports/main_report.Rmd not found. Skipping report generation.\n")
  }
}

# ==============================================================================
# Phase 6: Launch Shiny Application (Optional)
# ==============================================================================
cat("\n================================================================================\n")
cat("PHASE 6: SHINY WEB APPLICATION\n")
cat("================================================================================\n\n")

if (file.exists("shiny_app/app.R")) {
  cat("Shiny application available at: shiny_app/app.R\n")
  cat("\nTo launch Shiny app, run:\n")
  cat("  shiny::runApp('shiny_app/')\n\n")

  # Optionally auto-launch (commented out by default)
  # cat("Launching Shiny app...\n")
  # shiny::runApp("shiny_app/")
} else {
  cat("⚠  shiny_app/app.R not found. Skipping Shiny app.\n")
}

# ==============================================================================
# Summary and Completion
# ==============================================================================
cat("\n================================================================================\n")
cat("ANALYSIS COMPLETE\n")
cat("================================================================================\n\n")

cat("Outputs saved to:\n")
cat(sprintf("  Figures:  %s\n", here::here("output", "figures")))
cat(sprintf("  Tables:   %s\n", here::here("output", "tables")))
cat(sprintf("  Reports:  %s\n", here::here("output", "reports")))
cat(sprintf("  Networks: %s\n", here::here("output", "networks")))

cat("\nNext steps:\n")
cat("  1. Review HTML report: output/reports/bibliometric_analysis_UA.html\n")
cat("  2. Explore visualizations: output/figures/\n")
cat("  3. Check tables: output/tables/\n")
cat("  4. Launch Shiny app: shiny::runApp('shiny_app/')\n")

cat("\n================================================================================\n")
cat("Слава Україні! 🇺🇦\n")
cat("================================================================================\n")

# ==============================================================================
# Implementation Notes
# ==============================================================================
# This script provides the framework for the complete analysis pipeline.
# To complete the implementation, create the following files:
#
# CRITICAL FILES (implement first):
#   - R/01_data_loading.R       : Load Scopus data
#   - R/02_data_preprocessing.R : Clean and validate data
#   - R/06_thematic_analysis.R  : Thematic analysis + AI/LLM trends
#   - R/09_network_analysis.R   : Network analysis (5 types)
#   - R/10_visualization.R      : Generate all plots
#
# SUPPORTING FILES (implement next):
#   - R/03_descriptive_stats.R  : Descriptive statistics
#   - R/04_author_analysis.R    : Author analysis
#   - R/05_institution_analysis.R : Institutional analysis
#   - R/07_impact_analysis.R    : Impact analysis
#   - R/08_source_analysis.R    : Source analysis
#   - R/11_comparative_analysis.R : Comparative analysis
#
# REPORTING FILES:
#   - reports/main_report.Rmd   : Master report template
#   - reports/sections/*.Rmd    : Individual sections
#
# SHINY APP:
#   - shiny_app/app.R          : Interactive dashboard
#
# See /home/cc/.claude/plans/enumerated-herding-snowflake.md for detailed specs.
# ==============================================================================

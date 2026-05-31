#!/usr/bin/env Rscript
# ==============================================================================
# Verification Script - Check R Package Installation
# ==============================================================================
# Purpose: Verify that all required packages are installed correctly
# Usage: Rscript verify_installation.R
# ==============================================================================

cat("================================================================================\n")
cat("INSTALLATION VERIFICATION\n")
cat("================================================================================\n\n")

# Required packages by category
required_packages <- list(
  core = c("bibliometrix", "here", "dplyr", "tidyr", "stringr", "readr"),
  network = c("igraph", "visNetwork", "networkD3", "ggraph"),
  visualization = c("ggplot2", "ggrepel", "plotly", "patchwork", "ggalluvial",
                   "wordcloud2", "ggwordcloud", "RColorBrewer", "viridis", "circlize"),
  statistics = c("FactoMineR", "factoextra", "cluster", "dendextend"),
  reporting = c("rmarkdown", "knitr", "kableExtra", "DT", "flextable"),
  shiny = c("shiny", "shinydashboard", "shinyWidgets", "shinyjs"),
  utilities = c("lubridate", "scales", "openxlsx")
)

# Check each package
results <- list()
total_packages <- 0
installed_packages <- 0
missing_packages <- character()

cat("Checking installed packages...\n\n")

for (category in names(required_packages)) {
  cat(sprintf("[%s]\n", toupper(category)))

  for (pkg in required_packages[[category]]) {
    total_packages <- total_packages + 1

    if (require(pkg, character.only = TRUE, quietly = TRUE)) {
      version <- as.character(packageVersion(pkg))
      cat(sprintf("  ✓ %-20s %s\n", pkg, version))
      installed_packages <- installed_packages + 1
    } else {
      cat(sprintf("  ✗ %-20s NOT INSTALLED\n", pkg))
      missing_packages <- c(missing_packages, pkg)
    }
  }
  cat("\n")
}

# Summary
cat("================================================================================\n")
cat("SUMMARY\n")
cat("================================================================================\n")
cat(sprintf("Total packages checked: %d\n", total_packages))
cat(sprintf("Installed: %d\n", installed_packages))
cat(sprintf("Missing: %d\n", length(missing_packages)))

if (length(missing_packages) > 0) {
  cat("\nMissing packages:\n")
  for (pkg in missing_packages) {
    cat(sprintf("  - %s\n", pkg))
  }
  cat("\nTo install missing packages, run:\n")
  cat("  Rscript R/00_setup.R\n")
  cat("\nOr install individually:\n")
  cat(sprintf("  install.packages(c(%s))\n", paste0("'", paste(missing_packages, collapse = "', '"), "'")))
} else {
  cat("\n✓ All required packages are installed!\n")
}

cat("================================================================================\n")

# Check R version
cat("\nR Version Information:\n")
cat(sprintf("  R version: %s\n", R.version.string))
cat(sprintf("  Platform: %s\n", R.version$platform))

# Check library paths
cat("\nLibrary paths:\n")
for (path in .libPaths()) {
  cat(sprintf("  - %s\n", path))
}

cat("\n================================================================================\n")

# Return exit code
if (length(missing_packages) > 0) {
  quit(status = 1)
} else {
  quit(status = 0)
}

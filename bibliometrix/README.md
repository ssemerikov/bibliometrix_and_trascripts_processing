# Bibliometric Analysis System

Комплексна система бібліометричного аналізу для дослідження публікацій з автоматизованого оцінювання програмування (2008-2025).

## Overview

This system provides comprehensive bibliometric analysis using R and the bibliometrix package, generating:
- 40+ visualizations (PNG/SVG)
- 30+ statistical tables
- Interactive HTML reports in Ukrainian
- Shiny web application for data exploration

## Features

### 10 Core Analysis Types

1. **Загальна характеристика** - General characteristics, timeline, geographic distribution
2. **Аналіз авторів** - Author productivity, citations, collaboration networks
3. **Інституційний аналіз** - Leading institutions, international collaborations
4. **Тематичний аналіз** - Keywords, thematic maps, evolution, emerging vs traditional topics
5. **Аналіз впливовості** - Citations, foundational papers, impact metrics
6. **Аналіз джерел** - Journals, conferences, Bradford's Law
7. **Тренди та прогнози** - AI/LLM adoption (2023-2025), research gaps
8. **Мережевий аналіз** - 5 network types with full metrics
9. **Порівняльний аналіз** - Clustering method comparison
10. **Візуалізація** - Coordinate interpretation, spatial analysis

### Key Technologies

- **R** (v4.x+)
- **bibliometrix** - Core bibliometric analysis
- **ggplot2** - Visualizations
- **igraph** - Network analysis
- **Shiny** - Interactive web application
- **RMarkdown** - Report generation

## Installation

###Step 1: Install R and Dependencies

See `INSTALL.md` for detailed instructions.

Quick start (Ubuntu/Debian):
```bash
# Install R
sudo apt-get update
sudo apt-get install -y r-base r-base-dev

# Install system dependencies
sudo apt-get install -y libcurl4-openssl-dev libssl-dev libxml2-dev \
  libfontconfig1-dev libharfbuzz-dev libfribidi-dev
```

### Step 2: Install R Packages

```bash
cd /home/cc/claude_code/bibliometrix
Rscript R/00_setup.R
```

This installs 40+ required packages (~10-15 minutes).

### Step 3: Verify Installation

```bash
R --version
# Should show R version 4.x or higher
```

## Usage

### Run Complete Analysis

```bash
Rscript main.R
```

This executes the full pipeline:
1. Data loading
2. Data preprocessing
3. All 10 analyses
4. Visualization generation
5. Report compilation
6. Shiny app launch

### Run Individual Modules

```R
# In R console
source("config.R")
source("R/01_data_loading.R")      # Load data
source("R/06_thematic_analysis.R")  # Run thematic analysis
source("R/09_network_analysis.R")   # Run network analysis
```

### Launch Shiny App

```R
shiny::runApp("shiny_app/")
```

## Project Structure

```
bibliometrix/
├── R/                              # Analysis scripts
│   ├── 00_setup.R                 # Package installation
│   ├── 01_data_loading.R          # Data import
│   ├── 02_data_preprocessing.R    # Data cleaning
│   ├── 03-11_*.R                  # Analysis modules
│   └── utils/                     # Helper functions
│       ├── ukrainian_labels.R     # Ukrainian translations
│       ├── plotting_helpers.R     # Plotting functions
│       └── data_helpers.R         # Data utilities
├── data/
│   └── raw/                       # Original Scopus CSV
├── output/
│   ├── figures/                   # PNG/SVG visualizations
│   ├── tables/                    # CSV/Excel tables
│   ├── networks/                  # Network data files
│   └── reports/                   # HTML reports
├── reports/
│   ├── main_report.Rmd            # Master report template
│   └── sections/                  # Report sections
├── shiny_app/
│   ├── app.R                      # Shiny application
│   ├── ui/                        # UI components
│   └── server/                    # Server logic
├── config.R                        # Configuration
├── main.R                          # Master execution script
├── INSTALL.md                      # Installation guide
├── CLAUDE.md                       # Claude Code guidance
└── README.md                       # This file
```

## Configuration

Edit `config.R` to customize:

- **Time periods**: Traditional (2008-2020), Transition (2021-2022), AI Era (2023-2025)
- **Top-N values**: Number of items in rankings
- **Network parameters**: Node count, layout algorithm
- **Visualization settings**: Size, DPI, color palettes
- **AI keywords**: Terms for AI/LLM filtering

## Output

### Visualizations (output/figures/)

- Time series plots (annual production, trends)
- Network diagrams (5 types: co-citation, coupling, collaboration, etc.)
- Thematic maps (strategic diagrams, evolution)
- Distribution charts (citations, Bradford's Law, Lotka's Law)
- Word clouds (overall and by period)
- Comparative visualizations

All saved as PNG (300 DPI) and SVG formats.

### Tables (output/tables/)

- Top authors, institutions, sources, keywords
- Citation rankings
- Network metrics
- Emerging vs traditional topics
- All saved as CSV (UTF-8 encoding)

### Reports (output/reports/)

- **main_report.html**: Comprehensive Ukrainian-language report (~50-80 pages)
- Interactive tables and plots
- Full analysis results

### Shiny App

Interactive dashboard with tabs for:
- Overview
- Authors
- Institutions
- Topics
- Citations
- Networks
- Trends
- Export

## Data

### Input Data

- **Source**: Scopus export (December 2, 2025)
- **Documents**: 105 publications
- **Period**: 2008-2025
- **Topic**: Automated Programming Assessment and Exercise Generation
- **Format**: CSV with 46 metadata fields

### Data Fields

- Authors, affiliations, countries
- Title, abstract, keywords
- Year, source, document type
- Citations (local and global)
- DOI, references
- Funding information

## Key Analyses

### 1. Thematic Analysis (R/06_thematic_analysis.R)

- Keyword frequency analysis
- Co-word networks
- Thematic maps (4 quadrants)
- Temporal evolution (Sankey diagram)
- Conceptual structure (MCA + clustering)
- **AI/LLM trend analysis** (2023-2025 focus)

### 2. Network Analysis (R/09_network_analysis.R)

Creates 5 network types:
1. **Co-citation network**: References cited together
2. **Bibliographic coupling**: Manuscripts sharing references
3. **Author collaboration**: Co-authorship patterns
4. **Country collaboration**: International cooperation
5. **Keyword co-occurrence**: Topic relationships

For each network:
- Density, centralization, clustering coefficient
- Community detection (Louvain algorithm)
- Central nodes (degree, betweenness, closeness, PageRank)
- Hub identification

### 3. Comparative Analysis (R/11_comparative_analysis.R)

- Compare clustering results from different methods
- Sankey diagram showing document flow
- Consistency metrics
- Methodological implications

## Customization

### Adding New Analyses

1. Create new R script in `R/` directory
2. Follow naming convention: `##_analysis_name.R`
3. Load required libraries and utilities
4. Save results and visualizations
5. Add to `main.R` pipeline

### Modifying Visualizations

Edit `R/utils/plotting_helpers.R`:
- Custom themes
- Color palettes
- Plot templates

### Adding Ukrainian Translations

Edit `R/utils/ukrainian_labels.R`:
- Add new label keys
- Update existing translations
- Use `get_label("key")` function

## Troubleshooting

### R Installation Issues

```bash
# Check R installation
R --version

# Check installed packages
Rscript -e "installed.packages()[,c('Package','Version')]"
```

### Package Installation Failures

```R
# Install individual package
install.packages("bibliometrix", dependencies = TRUE)

# Check for system dependencies
# See INSTALL.md for required libraries
```

### Unicode/UTF-8 Issues

```R
# Set encoding in R session
options(encoding = "UTF-8")
Sys.setlocale("LC_ALL", "en_US.UTF-8")
```

### Memory Issues

```R
# Increase memory limit (if on Windows)
memory.limit(size = 16000)

# Use caching for expensive operations
# Results are cached in cache/ directory
```

## Development Status

### Completed ✓

- [x] Project structure
- [x] Configuration system
- [x] Ukrainian labels (100+ terms)
- [x] Plotting helpers
- [x] Data utilities
- [x] Package installation script
- [x] Installation guide
- [x] Documentation

### In Progress

- [ ] Data loading module
- [ ] All 11 analysis modules
- [ ] Visualization generation
- [ ] Report templates
- [ ] Shiny application
- [ ] Master execution script

### To Create

The following files need to be implemented based on the plan:

1. **R/01_data_loading.R** - Load Scopus CSV using bibliometrix::convert2df()
2. **R/02_data_preprocessing.R** - Clean, validate, enrich data
3. **R/03_descriptive_stats.R** - General characteristics, timeline
4. **R/04_author_analysis.R** - Author metrics, collaboration networks
5. **R/05_institution_analysis.R** - Institutional analysis
6. **R/06_thematic_analysis.R** - Keywords, themes, AI/LLM trends
7. **R/07_impact_analysis.R** - Citations, impact metrics
8. **R/08_source_analysis.R** - Journals, conferences
9. **R/09_network_analysis.R** - All 5 network types
10. **R/10_visualization.R** - Generate all plots
11. **R/11_comparative_analysis.R** - Compare clustering methods
12. **reports/main_report.Rmd** - Master report template
13. **reports/sections/*.Rmd** - 11 report sections
14. **shiny_app/app.R** - Shiny dashboard
15. **main.R** - Master execution script

See `/home/cc/.claude/plans/enumerated-herding-snowflake.md` for detailed implementation specifications.

## References

- **bibliometrix**: https://www.bibliometrix.org/
- **bibliometrix CRAN**: https://cran.r-project.org/package=bibliometrix
- **Scopus**: https://www.scopus.com/

## License

This project is created for academic research purposes.

## Contact

For issues or questions, refer to the implementation plan in `.claude/plans/`.

## Acknowledgments

- bibliometrix package by Massimo Aria & Corrado Cuccurullo
- R Core Team
- All contributors to referenced R packages

---

**Note**: This is a comprehensive bibliometric analysis system. After installing R and running `R/00_setup.R`, you can execute individual analysis modules or run the complete pipeline via `main.R`.

For detailed implementation specifications, see the approved plan:
`/home/cc/.claude/plans/enumerated-herding-snowflake.md`

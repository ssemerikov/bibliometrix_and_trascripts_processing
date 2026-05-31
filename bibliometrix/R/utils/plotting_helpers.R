# ==============================================================================
# Plotting Helper Functions
# ==============================================================================
# Purpose: Custom plotting functions and themes for bibliometric visualizations
# Author: Claude Code
# Date: 2025-12-18
# ==============================================================================

library(ggplot2)
library(RColorBrewer)
library(scales)

# ==============================================================================
# Custom ggplot2 Theme for Bibliometric Analysis
# ==============================================================================

theme_biblio_ua <- function(base_size = 12, base_family = "sans") {
  theme_minimal(base_size = base_size, base_family = base_family) +
    theme(
      # Text elements
      plot.title = element_text(size = base_size + 2, face = "bold", hjust = 0.5, margin = margin(b = 10)),
      plot.subtitle = element_text(size = base_size, hjust = 0.5, margin = margin(b = 15)),
      axis.title = element_text(size = base_size, face = "bold"),
      axis.text = element_text(size = base_size - 1),
      legend.title = element_text(size = base_size, face = "bold"),
      legend.text = element_text(size = base_size - 1),
      legend.position = "bottom",

      # Grid and background
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "gray90", size = 0.3),
      panel.background = element_rect(fill = "white", color = NA),
      plot.background = element_rect(fill = "white", color = NA),

      # Margins
      plot.margin = margin(15, 15, 15, 15)
    )
}

# ==============================================================================
# Color Palette Functions
# ==============================================================================

# Get color palette
get_color_palette <- function(name = "Set2", n = 8) {
  if (n <= 8) {
    return(brewer.pal(min(n, 8), name))
  } else {
    return(colorRampPalette(brewer.pal(8, name))(n))
  }
}

# Get sequential color palette
get_sequential_palette <- function(name = "Blues", n = 9) {
  brewer.pal(min(n, 9), name)
}

# Get diverging color palette
get_diverging_palette <- function(name = "RdYlBu", n = 11) {
  brewer.pal(min(n, 11), name)
}

# ==============================================================================
# Save Plot Function
# ==============================================================================

save_plot_ua <- function(plot, filename, width = 10, height = 8, dpi = 300, formats = c("png", "svg")) {
  # Ensure output directory exists
  output_dir <- here::here("output", "figures")
  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE)
  }

  # Save in each format
  for (format in formats) {
    filepath <- file.path(output_dir, paste0(filename, ".", format))

    if (format == "png") {
      ggsave(
        filename = filepath,
        plot = plot,
        width = width,
        height = height,
        dpi = dpi,
        device = "png",
        bg = "white"
      )
    } else if (format == "svg") {
      ggsave(
        filename = filepath,
        plot = plot,
        width = width,
        height = height,
        device = "svg",
        bg = "white"
      )
    }

    cat(sprintf("✓ Saved: %s\n", filepath))
  }

  return(invisible(plot))
}

# ==============================================================================
# Plot Enhancement Functions
# ==============================================================================

# Add Ukrainian number formatting to plot
format_axis_numbers_ua <- function(plot) {
  plot +
    scale_y_continuous(labels = function(x) format(x, big.mark = " ", decimal.mark = ","))
}

# Add percentage labels (Ukrainian format)
add_percent_labels_ua <- function(data_col, digits = 1) {
  paste0(format(data_col * 100, digits = digits, decimal.mark = ","), "%")
}

# Wrap long labels
wrap_labels <- function(labels, width = 30) {
  sapply(labels, function(x) {
    paste(strwrap(x, width = width), collapse = "\n")
  }, USE.NAMES = FALSE)
}

# ==============================================================================
# Network Plot Helpers
# ==============================================================================

# Create network plot with Ukrainian labels
create_network_plot_ua <- function(net, title, layout = "fr", node_size = "degree",
                                   label_size = 0.7, edge_alpha = 0.3) {
  require(ggraph)
  require(igraph)

  ggraph(net, layout = layout) +
    geom_edge_link(aes(alpha = weight), show.legend = FALSE, color = "gray60") +
    geom_node_point(aes(size = .data[[node_size]]), color = "steelblue", alpha = 0.8) +
    geom_node_text(aes(label = name), size = label_size * 3, repel = TRUE, max.overlaps = 20) +
    scale_edge_alpha(range = c(0.1, edge_alpha)) +
    theme_void() +
    theme(
      plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
      plot.margin = margin(10, 10, 10, 10)
    ) +
    labs(title = title)
}

# ==============================================================================
# Specific Plot Type Functions
# ==============================================================================

# Create bar plot with Ukrainian formatting
create_bar_plot_ua <- function(data, x_col, y_col, title, x_label, y_label,
                               fill_color = "steelblue", top_n = NULL) {
  # Filter top N if specified
  if (!is.null(top_n)) {
    data <- data %>%
      arrange(desc(.data[[y_col]])) %>%
      slice(1:top_n)
  }

  ggplot(data, aes(x = reorder(.data[[x_col]], .data[[y_col]]), y = .data[[y_col]])) +
    geom_col(fill = fill_color, alpha = 0.8) +
    coord_flip() +
    labs(title = title, x = x_label, y = y_label) +
    theme_biblio_ua() +
    scale_y_continuous(labels = function(x) format(x, big.mark = " ", decimal.mark = ","))
}

# Create line plot for time series
create_timeline_plot_ua <- function(data, x_col, y_col, title, x_label, y_label,
                                    color = "steelblue", add_points = TRUE) {
  p <- ggplot(data, aes(x = .data[[x_col]], y = .data[[y_col]])) +
    geom_line(color = color, size = 1) +
    labs(title = title, x = x_label, y = y_label) +
    theme_biblio_ua() +
    scale_y_continuous(labels = function(x) format(x, big.mark = " ", decimal.mark = ","))

  if (add_points) {
    p <- p + geom_point(color = color, size = 2.5)
  }

  return(p)
}

# Create word cloud (simple version for high-frequency words)
create_wordcloud_simple <- function(keywords_df, freq_col = "Freq", word_col = "Words",
                                   max_words = 50, title = NULL) {
  require(wordcloud2)

  wc_data <- keywords_df %>%
    select(word = .data[[word_col]], freq = .data[[freq_col]]) %>%
    arrange(desc(freq)) %>%
    slice(1:max_words)

  # For static output, use regular wordcloud
  require(wordcloud)
  par(bg = "white")
  wordcloud(words = wc_data$word,
           freq = wc_data$freq,
           min.freq = 1,
           max.words = max_words,
           random.order = FALSE,
           rot.per = 0.35,
           colors = brewer.pal(8, "Dark2"))

  if (!is.null(title)) {
    title(main = title, cex.main = 1.5)
  }
}

# ==============================================================================
# Table Formatting for Reports
# ==============================================================================

# Format table for HTML output
format_table_html <- function(df, caption = NULL, digits = 2) {
  require(kableExtra)

  df %>%
    kable("html", caption = caption, digits = digits) %>%
    kable_styling(bootstrap_options = c("striped", "hover", "condensed"),
                 full_width = FALSE,
                 position = "center") %>%
    scroll_box(width = "100%", height = "400px")
}

# Format table for interactive display
format_table_interactive <- function(df, caption = NULL, page_length = 10) {
  require(DT)

  datatable(df,
           caption = caption,
           options = list(
             pageLength = page_length,
             scrollX = TRUE,
             dom = 'Bfrtip',
             buttons = c('copy', 'csv', 'excel')
           ),
           filter = "top",
           rownames = FALSE)
}

# ==============================================================================
# Export
# ==============================================================================
cat("✓ Plotting helpers loaded successfully\n")

# ==============================================================================
# Network Analysis Module (CRITICAL)
# ==============================================================================
# Purpose: Generate and analyze 5 types of bibliometric networks
# Author: Claude Code
# Date: 2025-12-19
# ==============================================================================

cat("\n================================================================================\n")
cat("NETWORK ANALYSIS (CRITICAL MODULE - 5 Network Types)\n")
cat("================================================================================\n\n")

# Load required libraries
suppressPackageStartupMessages({
  library(bibliometrix)
  library(here)
  library(dplyr)
  library(igraph)
  library(visNetwork)
  library(networkD3)
})

# Ensure config and data are loaded
if (!exists("config")) source(here("config.R"))
if (!exists("M_clean")) M_clean <- readRDS(here("data", "processed", "M_clean.rds"))

# CRITICAL FIX: Convert tibble to data.frame for bibliometrix compatibility
# bibliometrix::biblioNetwork() requires data.frame, not tibble (tbl_df)
M_clean <- as.data.frame(M_clean)
cat("  ✓ Converted M_clean to data.frame for bibliometrix compatibility\n")

# Source utilities
source(here("R", "utils", "ukrainian_labels.R"))

# Create results list
results_network <- list()

# Create network output directory
network_dir <- here(config$output$networks_dir)
if (!dir.exists(network_dir)) {
  dir.create(network_dir, recursive = TRUE)
}

# ==============================================================================
# 1. KEYWORD CO-OCCURRENCE NETWORK
# ==============================================================================

cat("1. Creating keyword co-occurrence network...\n")

tryCatch({
  # Create keyword co-occurrence network using author keywords
  NetMatrix_keywords <- biblioNetwork(M_clean,
                                      analysis = "co-occurrences",
                                      network = "keywords",
                                      sep = ";")

  # Create igraph object
  net_keywords <- graph_from_adjacency_matrix(NetMatrix_keywords,
                                              mode = "undirected",
                                              weighted = TRUE)

  # Remove isolates if configured
  if (config$network$remove_isolates) {
    isolated <- which(degree(net_keywords) == 0)
    if (length(isolated) > 0) {
      net_keywords <- delete.vertices(net_keywords, isolated)
    }
  }

  # Get top N nodes by degree
  if (vcount(net_keywords) > config$network$n_nodes) {
    degrees <- degree(net_keywords)
    top_nodes <- names(sort(degrees, decreasing = TRUE))[1:config$network$n_nodes]
    net_keywords <- induced_subgraph(net_keywords, top_nodes)
  }

  # Network metrics
  kw_metrics <- data.frame(
    Node = V(net_keywords)$name,
    Degree = degree(net_keywords),
    Betweenness = betweenness(net_keywords),
    Closeness = closeness(net_keywords),
    PageRank = page_rank(net_keywords)$vector
  ) %>%
    arrange(desc(Degree))

  results_network$keyword_network <- list(
    graph = net_keywords,
    matrix = NetMatrix_keywords,
    metrics = kw_metrics,
    n_nodes = vcount(net_keywords),
    n_edges = ecount(net_keywords),
    density = edge_density(net_keywords),
    avg_degree = mean(degree(net_keywords))
  )

  cat(sprintf("  ✓ Keyword network: %d nodes, %d edges\n",
              vcount(net_keywords),
              ecount(net_keywords)))

  # Detect communities
  communities_kw <- cluster_louvain(net_keywords)
  V(net_keywords)$community <- membership(communities_kw)

  results_network$keyword_communities <- data.frame(
    Keyword = V(net_keywords)$name,
    Community = membership(communities_kw)
  )

  cat(sprintf("  ✓ Detected %d keyword communities\n",
              max(membership(communities_kw))))

  # Save network
  saveRDS(results_network$keyword_network,
          file = here(network_dir, "keyword_network.rds"))

}, error = function(e) {
  cat("  ✗ Keyword network creation failed:", e$message, "\n")
  results_network$keyword_network <- NULL
})

# ==============================================================================
# 2. AUTHOR COLLABORATION NETWORK
# ==============================================================================

cat("\n2. Creating author collaboration network...\n")

tryCatch({
  # Create author collaboration network
  NetMatrix_authors <- biblioNetwork(M_clean,
                                     analysis = "collaboration",
                                     network = "authors",
                                     sep = ";")

  # Create igraph object
  net_authors <- graph_from_adjacency_matrix(NetMatrix_authors,
                                             mode = "undirected",
                                             weighted = TRUE)

  # Remove isolates
  if (config$network$remove_isolates) {
    isolated <- which(degree(net_authors) == 0)
    if (length(isolated) > 0) {
      net_authors <- delete.vertices(net_authors, isolated)
    }
  }

  # Get top N nodes
  if (vcount(net_authors) > config$network$n_nodes) {
    degrees <- degree(net_authors)
    top_nodes <- names(sort(degrees, decreasing = TRUE))[1:config$network$n_nodes]
    net_authors <- induced_subgraph(net_authors, top_nodes)
  }

  # Network metrics
  author_metrics <- data.frame(
    Author = V(net_authors)$name,
    Degree = degree(net_authors),
    Betweenness = betweenness(net_authors),
    Closeness = closeness(net_authors)
  ) %>%
    arrange(desc(Degree))

  results_network$author_network <- list(
    graph = net_authors,
    matrix = NetMatrix_authors,
    metrics = author_metrics,
    n_nodes = vcount(net_authors),
    n_edges = ecount(net_authors),
    density = edge_density(net_authors),
    n_components = components(net_authors)$no
  )

  cat(sprintf("  ✓ Author network: %d nodes, %d edges, %d components\n",
              vcount(net_authors),
              ecount(net_authors),
              components(net_authors)$no))

  # Communities
  if (vcount(net_authors) > 2) {
    communities_auth <- cluster_louvain(net_authors)
    results_network$author_communities <- data.frame(
      Author = V(net_authors)$name,
      Community = membership(communities_auth)
    )
    cat(sprintf("  ✓ Detected %d author communities\n",
                max(membership(communities_auth))))
  }

  # Save network
  saveRDS(results_network$author_network,
          file = here(network_dir, "author_network.rds"))

}, error = function(e) {
  cat("  ✗ Author network creation failed:", e$message, "\n")
  results_network$author_network <- NULL
})

# ==============================================================================
# 3. CO-CITATION NETWORK
# ==============================================================================

cat("\n3. Creating co-citation network...\n")

tryCatch({
  # Create co-citation network
  NetMatrix_cocit <- biblioNetwork(M_clean,
                                   analysis = "co-citation",
                                   network = "references",
                                   sep = ";")

  # Create igraph object
  net_cocit <- graph_from_adjacency_matrix(NetMatrix_cocit,
                                           mode = "undirected",
                                           weighted = TRUE)

  # Remove isolates
  if (config$network$remove_isolates) {
    isolated <- which(degree(net_cocit) == 0)
    if (length(isolated) > 0) {
      net_cocit <- delete.vertices(net_cocit, isolated)
    }
  }

  # Get top N nodes
  if (vcount(net_cocit) > config$network$n_nodes) {
    degrees <- degree(net_cocit)
    top_nodes <- names(sort(degrees, decreasing = TRUE))[1:config$network$n_nodes]
    net_cocit <- induced_subgraph(net_cocit, top_nodes)
  }

  # Network metrics
  cocit_metrics <- data.frame(
    Reference = V(net_cocit)$name,
    Degree = degree(net_cocit),
    Betweenness = betweenness(net_cocit)
  ) %>%
    arrange(desc(Degree))

  results_network$cocitation_network <- list(
    graph = net_cocit,
    matrix = NetMatrix_cocit,
    metrics = cocit_metrics,
    n_nodes = vcount(net_cocit),
    n_edges = ecount(net_cocit),
    density = edge_density(net_cocit)
  )

  cat(sprintf("  ✓ Co-citation network: %d nodes, %d edges\n",
              vcount(net_cocit),
              ecount(net_cocit)))

  # Save network
  saveRDS(results_network$cocitation_network,
          file = here(network_dir, "cocitation_network.rds"))

}, error = function(e) {
  cat("  ✗ Co-citation network creation failed:", e$message, "\n")
  results_network$cocitation_network <- NULL
})

# ==============================================================================
# 4. BIBLIOGRAPHIC COUPLING NETWORK
# ==============================================================================

cat("\n4. Creating bibliographic coupling network...\n")

tryCatch({
  # Create bibliographic coupling network
  NetMatrix_coupling <- biblioNetwork(M_clean,
                                      analysis = "coupling",
                                      network = "references",
                                      sep = ";")

  # Create igraph object
  net_coupling <- graph_from_adjacency_matrix(NetMatrix_coupling,
                                              mode = "undirected",
                                              weighted = TRUE)

  # Remove isolates
  if (config$network$remove_isolates) {
    isolated <- which(degree(net_coupling) == 0)
    if (length(isolated) > 0) {
      net_coupling <- delete.vertices(net_coupling, isolated)
    }
  }

  # Get top N nodes
  if (vcount(net_coupling) > config$network$n_nodes) {
    degrees <- degree(net_coupling)
    top_nodes <- names(sort(degrees, decreasing = TRUE))[1:config$network$n_nodes]
    net_coupling <- induced_subgraph(net_coupling, top_nodes)
  }

  # Network metrics
  coupling_metrics <- data.frame(
    Document = V(net_coupling)$name,
    Degree = degree(net_coupling),
    Betweenness = betweenness(net_coupling)
  ) %>%
    arrange(desc(Degree))

  results_network$coupling_network <- list(
    graph = net_coupling,
    matrix = NetMatrix_coupling,
    metrics = coupling_metrics,
    n_nodes = vcount(net_coupling),
    n_edges = ecount(net_coupling),
    density = edge_density(net_coupling)
  )

  cat(sprintf("  ✓ Bibliographic coupling network: %d nodes, %d edges\n",
              vcount(net_coupling),
              ecount(net_coupling)))

  # Communities
  if (vcount(net_coupling) > 2) {
    communities_coup <- cluster_louvain(net_coupling)
    results_network$coupling_communities <- data.frame(
      Document = V(net_coupling)$name,
      Community = membership(communities_coup)
    )
    cat(sprintf("  ✓ Detected %d thematic clusters\n",
                max(membership(communities_coup))))
  }

  # Save network
  saveRDS(results_network$coupling_network,
          file = here(network_dir, "coupling_network.rds"))

}, error = function(e) {
  cat("  ✗ Bibliographic coupling network creation failed:", e$message, "\n")
  results_network$coupling_network <- NULL
})

# ==============================================================================
# 5. COUNTRY COLLABORATION NETWORK
# ==============================================================================

cat("\n5. Creating country collaboration network...\n")

tryCatch({
  if ("AU_CO" %in% colnames(M_clean) && !all(is.na(M_clean$AU_CO))) {
    # Create country collaboration network
    NetMatrix_countries <- biblioNetwork(M_clean,
                                         analysis = "collaboration",
                                         network = "countries",
                                         sep = ";")

    # Create igraph object
    net_countries <- graph_from_adjacency_matrix(NetMatrix_countries,
                                                 mode = "undirected",
                                                 weighted = TRUE)

    # Remove isolates
    if (config$network$remove_isolates) {
      isolated <- which(degree(net_countries) == 0)
      if (length(isolated) > 0) {
        net_countries <- delete.vertices(net_countries, isolated)
      }
    }

    # Network metrics
    country_metrics <- data.frame(
      Country = V(net_countries)$name,
      Degree = degree(net_countries),
      Betweenness = betweenness(net_countries),
      Closeness = closeness(net_countries)
    ) %>%
      arrange(desc(Degree))

    results_network$country_network <- list(
      graph = net_countries,
      matrix = NetMatrix_countries,
      metrics = country_metrics,
      n_nodes = vcount(net_countries),
      n_edges = ecount(net_countries),
      density = edge_density(net_countries)
    )

    cat(sprintf("  ✓ Country network: %d nodes, %d edges\n",
                vcount(net_countries),
                ecount(net_countries)))

    # Save network
    saveRDS(results_network$country_network,
            file = here(network_dir, "country_network.rds"))

  } else {
    cat("  ⚠ Country collaboration network not available (missing country data)\n")
    results_network$country_network <- NULL
  }

}, error = function(e) {
  cat("  ✗ Country network creation failed:", e$message, "\n")
  results_network$country_network <- NULL
})

# ==============================================================================
# 6. Network Summary Statistics
# ==============================================================================

cat("\n6. Calculating overall network statistics...\n")

network_summary <- data.frame(
  Network_Type = character(),
  Nodes = integer(),
  Edges = integer(),
  Density = numeric(),
  Avg_Degree = numeric(),
  Components = integer(),
  Clustering = numeric(),
  stringsAsFactors = FALSE
)

# Add statistics for each network
network_list <- list(
  "Keyword Co-occurrence" = results_network$keyword_network$graph,
  "Author Collaboration" = results_network$author_network$graph,
  "Co-citation" = results_network$cocitation_network$graph,
  "Bibliographic Coupling" = results_network$coupling_network$graph,
  "Country Collaboration" = if(!is.null(results_network$country_network)) results_network$country_network$graph else NULL
)

for (net_name in names(network_list)) {
  net <- network_list[[net_name]]
  if (!is.null(net) && is.igraph(net)) {
    network_summary <- rbind(network_summary, data.frame(
      Network_Type = net_name,
      Nodes = vcount(net),
      Edges = ecount(net),
      Density = round(edge_density(net), 4),
      Avg_Degree = round(mean(degree(net)), 2),
      Components = components(net)$no,
      Clustering = round(transitivity(net, type = "global"), 4)
    ))
  }
}

results_network$network_summary <- network_summary

cat("\nNetwork summary:\n")
print(network_summary)

# ==============================================================================
# 7. Hub Identification
# ==============================================================================

cat("\n7. Identifying network hubs...\n")

# Identify hubs in each network (top nodes by degree centrality)
hubs <- list()

if (!is.null(results_network$keyword_network)) {
  hubs$keywords <- head(results_network$keyword_network$metrics, 10)
  cat(sprintf("  • Top keyword hub: %s (degree: %d)\n",
              hubs$keywords$Node[1],
              hubs$keywords$Degree[1]))
}

if (!is.null(results_network$author_network)) {
  hubs$authors <- head(results_network$author_network$metrics, 10)
  cat(sprintf("  • Top author hub: %s (degree: %d)\n",
              hubs$authors$Author[1],
              hubs$authors$Degree[1]))
}

results_network$network_hubs <- hubs

# ==============================================================================
# Save Results
# ==============================================================================

cat("\nSaving network analysis results...\n")

# Save all results
saveRDS(results_network, file = here(network_dir, "network_analysis_complete.rds"))

# Export network metrics
if (!is.null(results_network$keyword_network)) {
  write.csv(results_network$keyword_network$metrics,
            file = here(config$output$tables_dir, "keyword_network_metrics.csv"),
            row.names = FALSE)
}

if (!is.null(results_network$author_network)) {
  write.csv(results_network$author_network$metrics,
            file = here(config$output$tables_dir, "author_network_metrics.csv"),
            row.names = FALSE)
}

write.csv(network_summary,
          file = here(config$output$tables_dir, "network_summary.csv"),
          row.names = FALSE)

cat(sprintf("  ✓ Results saved to: %s\n", network_dir))

# ==============================================================================
# Summary
# ==============================================================================

cat("\n================================================================================\n")
cat("NETWORK ANALYSIS COMPLETE (CRITICAL MODULE)\n")
cat("================================================================================\n")
cat("✓ Generated 5 types of bibliometric networks:\n")
for (i in 1:nrow(network_summary)) {
  cat(sprintf("  %d. %s: %d nodes, %d edges\n",
              i,
              network_summary$Network_Type[i],
              network_summary$Nodes[i],
              network_summary$Edges[i]))
}
cat(sprintf("\n✓ All networks saved to: %s\n", config$output$networks_dir))
cat("\nNext: Run R/10_visualization.R\n")
cat("================================================================================\n\n")

# Clean up
rm(network_dir, network_summary, network_list, hubs)
if (exists("net_keywords")) rm(net_keywords, NetMatrix_keywords, kw_metrics, communities_kw)
if (exists("net_authors")) rm(net_authors, NetMatrix_authors, author_metrics)
if (exists("net_cocit")) rm(net_cocit, NetMatrix_cocit, cocit_metrics)
if (exists("net_coupling")) rm(net_coupling, NetMatrix_coupling, coupling_metrics, communities_coup)
if (exists("net_countries")) rm(net_countries, NetMatrix_countries, country_metrics)
if (exists("isolated")) rm(isolated)
if (exists("degrees")) rm(degrees)
if (exists("top_nodes")) rm(top_nodes)
if (exists("net_name")) rm(net_name)
if (exists("net")) rm(net)
if (exists("i")) rm(i)

# ==============================================================================
# Interactive Bibliometric Analysis Dashboard
# ==============================================================================
# Purpose: Shiny web application for exploring bibliometric data
# Authors: Mykhailo I. Oksanich, Serhiy O. Semerikov
# Development: Claude Code (Anthropic) - AI-powered development assistant
# Date: 2025-12-19
# ==============================================================================

# Load libraries
suppressPackageStartupMessages({
  library(shiny)
  library(shinydashboard)
  library(here)
  library(dplyr)
  library(ggplot2)
  library(plotly)
  library(DT)
  library(visNetwork)
  library(wordcloud2)
  library(igraph)
})

# Set working directory to project root
setwd(here::here())

# Load configuration and Ukrainian labels
source(here("config.R"))
source(here("R", "utils", "ukrainian_labels.R"))

# Load all analysis results
M_clean <- readRDS(here("data", "processed", "M_clean.rds"))
results_descriptive <- readRDS(here("output", "tables", "descriptive_stats.rds"))
results_author <- readRDS(here("output", "tables", "author_analysis.rds"))
results_thematic <- readRDS(here("output", "tables", "thematic_analysis.rds"))
results_impact <- readRDS(here("output", "tables", "impact_analysis.rds"))
results_source <- readRDS(here("output", "tables", "source_analysis.rds"))
results_network <- readRDS(here("output", "networks", "network_analysis_complete.rds"))
results_gaps <- readRDS(here("output", "tables", "research_gaps.rds"))

# ==============================================================================
# UI Definition
# ==============================================================================

ui <- dashboardPage(
  skin = "blue",

  # Header
  dashboardHeader(
    title = "Бібліометричний аналіз",
    titleWidth = 300
  ),

  # Sidebar
  dashboardSidebar(
    width = 300,
    sidebarMenu(
      menuItem("Огляд", tabName = "overview", icon = icon("dashboard")),
      menuItem("Автори", tabName = "authors", icon = icon("users")),
      menuItem("Ключові слова", tabName = "keywords", icon = icon("tags")),
      menuItem("Джерела", tabName = "sources", icon = icon("book")),
      menuItem("Мережі", tabName = "networks", icon = icon("project-diagram")),
      menuItem("Впливовість", tabName = "impact", icon = icon("star")),
      menuItem("Тренди", tabName = "trends", icon = icon("chart-line")),
      hr(),
      div(style = "padding: 15px;",
          p(strong("Датасет:"), style = "font-size: 12px;"),
          p(paste(nrow(M_clean), "документів"), style = "font-size: 11px; color: #999;"),
          p(paste(min(M_clean$PY), "-", max(M_clean$PY)), style = "font-size: 11px; color: #999;")
      )
    )
  ),

  # Body
  dashboardBody(
    tags$head(
      tags$style(HTML("
        .box-title { font-weight: bold; }
        .small-box { border-radius: 5px; }
        .nav-tabs-custom { border-radius: 5px; }
      "))
    ),

    tabItems(
      # Tab 1: Overview
      tabItem(
        tabName = "overview",
        h2("Огляд дослідницької області"),

        fluidRow(
          valueBoxOutput("total_docs", width = 3),
          valueBoxOutput("total_authors", width = 3),
          valueBoxOutput("total_citations", width = 3),
          valueBoxOutput("ai_percentage", width = 3)
        ),

        fluidRow(
          box(
            title = "Річна наукова продукція",
            status = "primary",
            solidHeader = TRUE,
            width = 8,
            plotlyOutput("annual_production_plot", height = 400)
          ),
          box(
            title = "Розподіл за періодами",
            status = "info",
            solidHeader = TRUE,
            width = 4,
            plotlyOutput("period_pie", height = 400)
          )
        ),

        fluidRow(
          box(
            title = "AI/LLM поширеність",
            status = "warning",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("ai_gauge", height = 300)
          ),
          box(
            title = "Типи документів",
            status = "success",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("doctype_bar", height = 300)
          )
        )
      ),

      # Tab 2: Authors
      tabItem(
        tabName = "authors",
        h2("Аналіз авторів"),

        fluidRow(
          box(
            title = "Найбільш продуктивні автори",
            status = "primary",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("top_authors_plot", height = 400)
          ),
          box(
            title = "Найбільш цитовані автори",
            status = "info",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("cited_authors_plot", height = 400)
          )
        ),

        fluidRow(
          box(
            title = "Таблиця авторів",
            status = "primary",
            solidHeader = TRUE,
            width = 12,
            DTOutput("authors_table")
          )
        ),

        fluidRow(
          box(
            title = "Мережа співпраці авторів",
            status = "warning",
            solidHeader = TRUE,
            width = 12,
            visNetworkOutput("author_network_vis", height = "500px")
          )
        )
      ),

      # Tab 3: Keywords
      tabItem(
        tabName = "keywords",
        h2("Аналіз ключових слів"),

        fluidRow(
          box(
            title = "Хмара ключових слів",
            status = "primary",
            solidHeader = TRUE,
            width = 6,
            wordcloud2Output("keyword_cloud", height = "400px")
          ),
          box(
            title = "Топ-20 ключових слів",
            status = "info",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("keyword_bar", height = 400)
          )
        ),

        fluidRow(
          box(
            title = "Перспективні vs традиційні теми",
            status = "warning",
            solidHeader = TRUE,
            width = 12,
            plotlyOutput("emerging_topics_plot", height = 400)
          )
        ),

        fluidRow(
          box(
            title = "AI/LLM тренди за роками",
            status = "success",
            solidHeader = TRUE,
            width = 12,
            plotlyOutput("ai_trends_plot", height = 350)
          )
        )
      ),

      # Tab 4: Sources
      tabItem(
        tabName = "sources",
        h2("Аналіз джерел публікацій"),

        fluidRow(
          box(
            title = "Топ-15 джерел",
            status = "primary",
            solidHeader = TRUE,
            width = 8,
            plotlyOutput("sources_bar", height = 400)
          ),
          box(
            title = "Зони Бредфорда",
            status = "info",
            solidHeader = TRUE,
            width = 4,
            plotlyOutput("bradford_pie", height = 400)
          )
        ),

        fluidRow(
          box(
            title = "Таблиця джерел",
            status = "primary",
            solidHeader = TRUE,
            width = 12,
            DTOutput("sources_table")
          )
        )
      ),

      # Tab 5: Networks
      tabItem(
        tabName = "networks",
        h2("Мережевий аналіз"),

        fluidRow(
          box(
            title = "Тип мережі",
            status = "primary",
            solidHeader = TRUE,
            width = 12,
            selectInput("network_type",
                       "Оберіть тип мережі:",
                       choices = c(
                         "Співвиникнення ключових слів" = "keyword",
                         "Співпраця авторів" = "author",
                         "Кон-цитування" = "cocitation",
                         "Бібліографічний зв'язок" = "coupling"
                       ),
                       selected = "keyword")
          )
        ),

        fluidRow(
          box(
            title = "Візуалізація мережі",
            status = "info",
            solidHeader = TRUE,
            width = 8,
            visNetworkOutput("network_vis", height = "600px")
          ),
          box(
            title = "Метрики мережі",
            status = "warning",
            solidHeader = TRUE,
            width = 4,
            uiOutput("network_stats"),
            hr(),
            DTOutput("network_metrics_table", height = "450px")
          )
        )
      ),

      # Tab 6: Impact
      tabItem(
        tabName = "impact",
        h2("Аналіз впливовості"),

        fluidRow(
          box(
            title = "Найбільш цитовані роботи",
            status = "primary",
            solidHeader = TRUE,
            width = 12,
            DTOutput("top_cited_table")
          )
        ),

        fluidRow(
          box(
            title = "Розподіл цитувань",
            status = "info",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("citation_dist", height = 350)
          ),
          box(
            title = "Цитування за роками",
            status = "warning",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("citation_trends_plot", height = 350)
          )
        ),

        fluidRow(
          box(
            title = "Вплив за періодами",
            status = "success",
            solidHeader = TRUE,
            width = 12,
            plotlyOutput("impact_by_period_plot", height = 300)
          )
        )
      ),

      # Tab 7: Trends
      tabItem(
        tabName = "trends",
        h2("Тренди та прогалини"),

        fluidRow(
          box(
            title = "AI/LLM адопція за роками",
            status = "primary",
            solidHeader = TRUE,
            width = 12,
            plotlyOutput("ai_adoption_plot", height = 350)
          )
        ),

        fluidRow(
          box(
            title = "Дослідницькі прогалини",
            status = "warning",
            solidHeader = TRUE,
            width = 6,
            plotlyOutput("gaps_summary_plot", height = 350)
          ),
          box(
            title = "Порівняння періодів",
            status = "info",
            solidHeader = TRUE,
            width = 6,
            DTOutput("period_comparison_table", height = 350)
          )
        ),

        fluidRow(
          box(
            title = "Рекомендації для майбутніх досліджень",
            status = "success",
            solidHeader = TRUE,
            width = 12,
            DTOutput("recommendations_table")
          )
        )
      )
    )
  )
)

# ==============================================================================
# Server Logic
# ==============================================================================

server <- function(input, output, session) {

  # ==============================================================================
  # Tab 1: Overview
  # ==============================================================================

  output$total_docs <- renderValueBox({
    valueBox(
      nrow(M_clean),
      "Документів",
      icon = icon("file-alt"),
      color = "blue"
    )
  })

  output$total_authors <- renderValueBox({
    n_authors <- length(unique(unlist(strsplit(M_clean$AU, ";"))))
    valueBox(
      n_authors,
      "Унікальних авторів",
      icon = icon("users"),
      color = "green"
    )
  })

  output$total_citations <- renderValueBox({
    total_cit <- sum(M_clean$TC, na.rm = TRUE)
    valueBox(
      format(total_cit, big.mark = " "),
      "Цитувань",
      icon = icon("quote-right"),
      color = "yellow"
    )
  })

  output$ai_percentage <- renderValueBox({
    ai_pct <- sum(M_clean$IS_AI_RELATED) / nrow(M_clean) * 100
    valueBox(
      sprintf("%.1f%%", ai_pct),
      "AI/LLM публікацій",
      icon = icon("robot"),
      color = "red"
    )
  })

  output$annual_production_plot <- renderPlotly({
    annual_data <- results_descriptive$annual_production

    plot_ly(annual_data, x = ~PY, y = ~n_documents, type = 'scatter', mode = 'lines+markers',
            line = list(color = 'rgb(31, 119, 180)', width = 3),
            marker = list(size = 8, color = 'rgb(31, 119, 180)'),
            hovertemplate = paste('<b>Рік:</b> %{x}<br>',
                                '<b>Документи:</b> %{y}<br>',
                                '<extra></extra>')) %>%
      layout(xaxis = list(title = "Рік"),
             yaxis = list(title = "Кількість документів"),
             hovermode = 'closest')
  })

  output$period_pie <- renderPlotly({
    period_data <- results_descriptive$period_stats

    plot_ly(period_data, labels = ~TIME_PERIOD, values = ~n_documents, type = 'pie',
            textinfo = 'label+percent',
            marker = list(colors = c('#1f77b4', '#ff7f0e', '#2ca02c', '#d62728'))) %>%
      layout(showlegend = TRUE)
  })

  output$ai_gauge <- renderPlotly({
    ai_pct <- sum(M_clean$IS_AI_RELATED) / nrow(M_clean) * 100

    plot_ly(
      type = "indicator",
      mode = "gauge+number+delta",
      value = ai_pct,
      title = list(text = "% AI/LLM публікацій"),
      delta = list(reference = 50),
      gauge = list(
        axis = list(range = list(NULL, 100)),
        bar = list(color = "darkblue"),
        steps = list(
          list(range = c(0, 50), color = "lightgray"),
          list(range = c(50, 80), color = "lightblue"),
          list(range = c(80, 100), color = "royalblue")
        ),
        threshold = list(
          line = list(color = "red", width = 4),
          thickness = 0.75,
          value = 90
        )
      )
    )
  })

  output$doctype_bar <- renderPlotly({
    doctype_data <- results_descriptive$doc_type_stats

    plot_ly(doctype_data, x = ~n, y = ~reorder(DT, n), type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(44, 160, 44)'),
            text = ~paste0(n, " (", sprintf("%.1f%%", pct), ")"),
            textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Кількість"))
  })

  # ==============================================================================
  # Tab 2: Authors
  # ==============================================================================

  output$top_authors_plot <- renderPlotly({
    top_auth <- head(results_author$top_authors, 15)

    plot_ly(top_auth, x = ~n_documents, y = ~reorder(Author, n_documents),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(31, 119, 180)'),
            text = ~n_documents, textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Кількість публікацій"))
  })

  output$cited_authors_plot <- renderPlotly({
    cited_auth <- head(results_author$author_citations, 15)

    plot_ly(cited_auth, x = ~total_citations, y = ~reorder(Author, total_citations),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(255, 127, 14)'),
            text = ~total_citations, textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Цитування"))
  })

  output$authors_table <- renderDT({
    auth_data <- results_author$top_authors %>%
      head(50)

    datatable(auth_data,
              options = list(pageLength = 20, scrollX = TRUE),
              rownames = FALSE)
  })

  output$author_network_vis <- renderVisNetwork({
    if (!is.null(results_network$author_network$graph)) {
      net <- results_network$author_network$graph

      nodes <- data.frame(
        id = V(net)$name,
        label = V(net)$name,
        group = if(!is.null(V(net)$community)) V(net)$community else 1,
        value = degree(net)
      )

      edges_list <- as_edgelist(net)
      edges <- data.frame(
        from = edges_list[,1],
        to = edges_list[,2]
      )

      visNetwork(nodes, edges) %>%
        visOptions(highlightNearest = TRUE, nodesIdSelection = TRUE) %>%
        visPhysics(stabilization = TRUE)
    }
  })

  # ==============================================================================
  # Tab 3: Keywords
  # ==============================================================================

  output$keyword_cloud <- renderWordcloud2({
    kw_data <- results_thematic$keyword_freq_de %>%
      head(100)

    wordcloud2(kw_data[, c("Keyword", "Frequency")],
              size = 0.5,
              color = 'random-light',
              backgroundColor = "white")
  })

  output$keyword_bar <- renderPlotly({
    top_kw <- head(results_thematic$keyword_freq_de, 20)

    plot_ly(top_kw, x = ~Frequency, y = ~reorder(Keyword, Frequency),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(44, 160, 44)'),
            text = ~Frequency, textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Частота"))
  })

  output$emerging_topics_plot <- renderPlotly({
    emerging <- results_thematic$emerging_topics %>%
      filter(Category == "Emerging") %>%
      arrange(desc(Growth)) %>%
      head(15)

    plot_ly(emerging, x = ~Growth, y = ~reorder(Keyword, Growth),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(255, 127, 14)'),
            text = ~sprintf("%.1f%%", Growth),
            textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Приріст (%)"))
  })

  output$ai_trends_plot <- renderPlotly({
    ai_trends <- results_thematic$ai_by_period

    plot_ly(ai_trends, x = ~TIME_PERIOD, y = ~pct_ai, type = 'scatter',
            mode = 'lines+markers',
            line = list(color = 'rgb(214, 39, 40)', width = 3),
            marker = list(size = 10)) %>%
      layout(yaxis = list(title = "% AI/LLM"),
             xaxis = list(title = ""))
  })

  # ==============================================================================
  # Tab 4: Sources
  # ==============================================================================

  output$sources_bar <- renderPlotly({
    top_sources <- head(results_source$top_sources, 15)

    plot_ly(top_sources, x = ~n_documents, y = ~reorder(SO, n_documents),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(148, 103, 189)'),
            text = ~n_documents, textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Документи"))
  })

  output$bradford_pie <- renderPlotly({
    # Aggregate by bradford zone
    bradford_summary <- results_source$bradford_zones %>%
      group_by(bradford_zone) %>%
      summarise(N_Sources = n(), .groups = 'drop')

    plot_ly(bradford_summary, labels = ~bradford_zone, values = ~N_Sources, type = 'pie') %>%
      layout(title = "Розподіл джерел за законом Бредфорда")
  })

  output$sources_table <- renderDT({
    sources_data <- results_source$top_sources %>%
      head(50)

    datatable(sources_data,
              options = list(pageLength = 20, scrollX = TRUE),
              rownames = FALSE)
  })

  # ==============================================================================
  # Tab 5: Networks
  # ==============================================================================

  output$network_vis <- renderVisNetwork({
    net_type <- input$network_type

    net_obj <- switch(net_type,
                     "keyword" = results_network$keyword_network$graph,
                     "author" = results_network$author_network$graph,
                     "cocitation" = results_network$cocitation_network$graph,
                     "coupling" = results_network$coupling_network$graph,
                     NULL)

    if (!is.null(net_obj)) {
      nodes <- data.frame(
        id = V(net_obj)$name,
        label = V(net_obj)$name,
        group = if(!is.null(V(net_obj)$community)) V(net_obj)$community else 1,
        value = degree(net_obj),
        title = paste0("<b>", V(net_obj)$name, "</b><br>",
                      "Ступінь: ", degree(net_obj))
      )

      edges_list <- as_edgelist(net_obj)
      edges <- data.frame(
        from = edges_list[,1],
        to = edges_list[,2]
      )

      visNetwork(nodes, edges) %>%
        visOptions(highlightNearest = TRUE, nodesIdSelection = TRUE) %>%
        visPhysics(
          stabilization = list(enabled = TRUE, iterations = 1000),
          solver = "forceAtlas2Based",
          forceAtlas2Based = list(gravitationalConstant = -50, springLength = 100)
        ) %>%
        visInteraction(navigationButtons = TRUE, dragNodes = TRUE, dragView = TRUE, zoomView = TRUE) %>%
        visLayout(randomSeed = 42)
    }
  })

  output$network_stats <- renderUI({
    net_type <- input$network_type

    stats <- switch(net_type,
                   "keyword" = results_network$keyword_network,
                   "author" = results_network$author_network,
                   "cocitation" = results_network$cocitation_network,
                   "coupling" = results_network$coupling_network,
                   NULL)

    if (!is.null(stats)) {
      tagList(
        h4("Статистика мережі"),
        p(strong("Вузли:"), stats$n_nodes),
        p(strong("Ребра:"), stats$n_edges),
        p(strong("Щільність:"), sprintf("%.3f", stats$density)),
        p(strong("Сер. ступінь:"), sprintf("%.2f", stats$avg_degree))
      )
    }
  })

  output$network_metrics_table <- renderDT({
    net_type <- input$network_type

    metrics <- switch(net_type,
                     "keyword" = results_network$keyword_network$metrics,
                     "author" = results_network$author_network$metrics,
                     "cocitation" = results_network$cocitation_network$metrics,
                     "coupling" = results_network$coupling_network$metrics,
                     NULL)

    if (!is.null(metrics)) {
      # Round numeric columns for better display
      metrics_display <- head(metrics, 20)
      numeric_cols <- sapply(metrics_display, is.numeric)
      metrics_display[numeric_cols] <- lapply(metrics_display[numeric_cols], round, 2)

      datatable(metrics_display,
                options = list(
                  pageLength = 10,
                  scrollX = TRUE,
                  scrollY = "400px",
                  dom = 't',
                  autoWidth = TRUE,
                  columnDefs = list(
                    list(width = '100px', targets = 0),
                    list(width = '60px', targets = 1:ncol(metrics_display)-1)
                  )
                ),
                rownames = FALSE,
                class = 'compact cell-border stripe')
    }
  })

  # ==============================================================================
  # Tab 6: Impact
  # ==============================================================================

  output$top_cited_table <- renderDT({
    cited_docs <- results_impact$top_cited %>%
      head(20) %>%
      select(AU, TI, PY, SO, TC, TC_PER_YEAR)

    datatable(cited_docs,
              options = list(
                pageLength = 10,
                scrollX = TRUE,
                scrollY = "400px",
                autoWidth = TRUE
              ),
              rownames = FALSE,
              class = 'compact stripe')
  })

  output$citation_dist <- renderPlotly({
    plot_ly(M_clean, x = ~TC, type = 'histogram', nbinsx = 30,
            marker = list(color = 'rgb(31, 119, 180)')) %>%
      layout(xaxis = list(title = "Цитування"),
             yaxis = list(title = "Частота"))
  })

  output$citation_trends_plot <- renderPlotly({
    cit_trends <- results_impact$citation_trends

    plot_ly(cit_trends, x = ~PY, y = ~total_citations, type = 'scatter',
            mode = 'lines+markers',
            line = list(color = 'rgb(44, 160, 44)', width = 3),
            marker = list(size = 8)) %>%
      layout(xaxis = list(title = "Рік"),
             yaxis = list(title = "Цитування"))
  })

  output$impact_by_period_plot <- renderPlotly({
    impact_period <- results_impact$impact_by_period

    plot_ly(impact_period, x = ~TIME_PERIOD, y = ~avg_citations,
            type = 'bar',
            marker = list(color = c('rgb(31, 119, 180)', 'rgb(255, 127, 14)', 'rgb(44, 160, 44)')),
            text = ~sprintf("%.1f", avg_citations),
            textposition = 'auto') %>%
      layout(xaxis = list(title = ""),
             yaxis = list(title = "Середнє цитування"))
  })

  # ==============================================================================
  # Tab 7: Trends
  # ==============================================================================

  output$ai_adoption_plot <- renderPlotly({
    ai_trends <- M_clean %>%
      group_by(PY) %>%
      summarise(
        ai_pct = sum(IS_AI_RELATED) / n() * 100,
        total = n()
      )

    plot_ly(ai_trends, x = ~PY, y = ~ai_pct, type = 'scatter',
            mode = 'lines+markers',
            line = list(color = 'rgb(214, 39, 40)', width = 3),
            marker = list(size = 8)) %>%
      layout(xaxis = list(title = "Рік"),
             yaxis = list(title = "% AI/LLM публікацій"))
  })

  output$gaps_summary_plot <- renderPlotly({
    gaps <- results_gaps$gaps_summary

    plot_ly(gaps, x = ~Gaps_Identified, y = ~reorder(Category, Gaps_Identified),
            type = 'bar', orientation = 'h',
            marker = list(color = 'rgb(255, 127, 14)'),
            text = ~Gaps_Identified, textposition = 'auto') %>%
      layout(yaxis = list(title = ""),
             xaxis = list(title = "Кількість прогалин"))
  })

  output$period_comparison_table <- renderDT({
    period_comp <- results_descriptive$period_stats %>%
      select(TIME_PERIOD, n_documents, avg_citations, avg_citations_per_year)

    # Round numeric columns
    period_comp <- period_comp %>%
      mutate(
        avg_citations = round(avg_citations, 1),
        avg_citations_per_year = round(avg_citations_per_year, 2)
      )

    datatable(period_comp,
              options = list(
                pageLength = 10,
                dom = 't',
                scrollX = TRUE,
                autoWidth = TRUE
              ),
              rownames = FALSE,
              class = 'compact stripe')
  })

  output$recommendations_table <- renderDT({
    recs <- results_gaps$future_recommendations

    datatable(recs,
              options = list(
                pageLength = 10,
                scrollX = TRUE,
                scrollY = "400px",
                autoWidth = TRUE
              ),
              rownames = FALSE,
              class = 'compact stripe')
  })
}

# ==============================================================================
# Run Application
# ==============================================================================

shinyApp(ui = ui, server = server)

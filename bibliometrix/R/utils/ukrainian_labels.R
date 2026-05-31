# ==============================================================================
# Ukrainian Language Labels
# ==============================================================================
# Purpose: Central repository for all Ukrainian text labels used in analysis
# Author: Claude Code
# Date: 2025-12-18
# Encoding: UTF-8
# ==============================================================================

# ==============================================================================
# General Terms
# ==============================================================================
uk_labels <- list(
  # Basic fields
  year = "Рік",
  years = "Роки",
  author = "Автор",
  authors = "Автори",
  title = "Назва",
  citation = "Цитування",
  citations = "Цитування",
  document = "Документ",
  documents = "Документи",
  publication = "Публікація",
  publications = "Публікації",
  keyword = "Ключове слово",
  keywords = "Ключові слова",
  abstract = "Анотація",
  source = "Джерело",
  sources = "Джерела",
  journal = "Журнал",
  conference = "Конференція",
  affiliation = "Афіліація",
  affiliations = "Афіліації",
  country = "Країна",
  countries = "Країни",
  institution = "Інституція",
  institutions = "Інституції",

  # Metrics
  count = "Кількість",
  total = "Всього",
  frequency = "Частота",
  percentage = "Відсоток",
  rank = "Ранг",
  score = "Оцінка",

  # ==============================================================================
  # Analysis Section Titles
  # ==============================================================================
  descriptive = "Описова статистика",
  author_analysis = "Аналіз авторів",
  institution_analysis = "Інституційний аналіз",
  thematic_analysis = "Тематичний аналіз",
  impact_analysis = "Аналіз впливовості",
  source_analysis = "Аналіз джерел",
  network_analysis = "Мережевий аналіз",
  trends_analysis = "Тренди та прогнози",
  comparative_analysis = "Порівняльний аналіз",

  # ==============================================================================
  # Chart Titles
  # ==============================================================================
  chart_annual_prod = "Річна наукова продукція",
  chart_cumulative_prod = "Кумулятивна наукова продукція",
  chart_author_prod = "Продуктивність авторів за роками",
  chart_author_collab = "Мережа співпраці авторів",
  chart_country_collab = "Мережа співпраці між країнами",
  chart_institution_collab = "Мережа співпраці між інституціями",
  chart_keyword_cooccur = "Мережа спів-появи ключових слів",
  chart_cocitation = "Мережа кон-цитування",
  chart_coupling = "Мережа бібліографічного зв'язку",
  chart_thematic_map = "Тематична карта (стратегічна діаграма)",
  chart_thematic_evolution = "Еволюція тематики",
  chart_conceptual_structure = "Концептуальна структура",
  chart_citation_dist = "Розподіл цитувань",
  chart_bradford = "Закон Бредфорда",
  chart_lotka = "Закон Лотки",
  chart_geographic = "Географічний розподіл",
  chart_wordcloud = "Хмара ключових слів",
  chart_ai_trend = "Тренд використання AI/LLM",

  # ==============================================================================
  # Table Headers
  # ==============================================================================
  table_top_authors = "Найбільш продуктивні автори",
  table_top_cited_authors = "Найбільш цитовані автори",
  table_top_institutions = "Провідні інституції",
  table_top_countries = "Провідні країни",
  table_top_sources = "Провідні джерела публікацій",
  table_top_keywords = "Найбільш часті ключові слова",
  table_top_documents = "Найбільш цитовані документи",
  table_emerging_topics = "Перспективні теми (2023-2025)",
  table_traditional_topics = "Традиційні теми (2008-2020)",
  table_foundational = "Фундаментальні публікації",
  table_network_metrics = "Метрики мережевого аналізу",
  table_hubs = "Центральні вузли (хаби)",

  # ==============================================================================
  # Column Names
  # ==============================================================================
  col_author_name = "Ім'я автора",
  col_n_publications = "Кількість публікацій",
  col_n_citations = "Кількість цитувань",
  col_h_index = "h-індекс",
  col_g_index = "g-індекс",
  col_m_index = "m-індекс",
  col_avg_citations = "Середнє цитування",
  col_first_year = "Перший рік",
  col_last_year = "Останній рік",
  col_institution_name = "Назва інституції",
  col_country_name = "Назва країни",
  col_source_name = "Назва джерела",
  col_keyword_name = "Ключове слово",
  col_document_title = "Назва документу",
  col_doi = "DOI",
  col_year_pub = "Рік публікації",
  col_total_citations = "Загальна кількість цитувань",
  col_norm_citations = "Нормалізовані цитування",
  col_local_citations = "Локальні цитування",
  col_global_citations = "Глобальні цитування",

  # ==============================================================================
  # Bibliometric Metrics
  # ==============================================================================
  h_index = "h-індекс",
  g_index = "g-індекс",
  m_index = "m-індекс",
  tc = "TC (Total Citations - загальні цитування)",
  tc_per_year = "TC на рік",
  local_citations = "Локальні цитування",
  global_citations = "Глобальні цитування",
  norm_citations = "Нормалізовані цитування",

  # Network metrics
  density = "Щільність",
  centralization = "Централізація",
  avg_degree = "Середній ступінь",
  clustering_coef = "Коефіцієнт кластеризації",
  modularity = "Модулярність",
  n_communities = "Кількість спільнот",
  n_nodes = "Кількість вузлів",
  n_edges = "Кількість ребер",
  diameter = "Діаметр",
  avg_path_length = "Середня довжина шляху",

  # Centrality measures
  degree_centrality = "Центральність за ступенем",
  betweenness_centrality = "Центральність за посередництвом",
  closeness_centrality = "Центральність за близькістю",
  pagerank = "PageRank",
  eigenvector_centrality = "Власна центральність",

  # ==============================================================================
  # Thematic Map Quadrants
  # ==============================================================================
  quadrant_motor = "Рушійні теми",
  quadrant_motor_desc = "Високо розвинені та важливі теми",

  quadrant_niche = "Нішеві теми",
  quadrant_niche_desc = "Високо розвинені, але периферійні теми",

  quadrant_emerging = "Перспективні або зникаючі теми",
  quadrant_emerging_desc = "Слабо розвинені, але потенційно важливі",

  quadrant_basic = "Базові або трансверсальні теми",
  quadrant_basic_desc = "Важливі, але недостатньо розвинені",

  centrality = "Центральність (Важливість)",
  density_dev = "Щільність (Розвиненість)",

  # ==============================================================================
  # Time Period Labels
  # ==============================================================================
  period_traditional = "Традиційний період (2008-2020)",
  period_transition = "Перехідний період (2021-2022)",
  period_ai = "Ера AI/LLM (2023-2025)",
  period_all = "Весь період (2008-2025)",

  # ==============================================================================
  # Document Types
  # ==============================================================================
  article = "Стаття",
  conference_paper = "Конференційна стаття",
  review = "Огляд",
  book_chapter = "Розділ книги",
  editorial = "Редакційна стаття",
  letter = "Лист",
  note = "Примітка",

  # ==============================================================================
  # Analysis Terms
  # ==============================================================================
  collaboration = "Співпраця",
  co_authorship = "Співавторство",
  co_citation = "Ко-цитування",
  bibliographic_coupling = "Бібліографічний зв'язок",
  co_occurrence = "Спів-поява",
  productivity = "Продуктивність",
  impact = "Впливовість",
  growth_rate = "Темп зростання",
  trend = "Тренд",
  evolution = "Еволюція",

  # ==============================================================================
  # Statistical Terms
  # ==============================================================================
  mean = "Середнє",
  median = "Медіана",
  std_dev = "Стандартне відхилення",
  min_value = "Мінімум",
  max_value = "Максимум",
  sum_total = "Сума",
  proportion = "Частка",

  # ==============================================================================
  # Report Sections
  # ==============================================================================
  introduction = "Вступ",
  methodology = "Методологія",
  results = "Результати",
  discussion = "Обговорення",
  conclusion = "Висновки",
  conclusions = "Висновки",
  recommendations = "Рекомендації",
  limitations = "Обмеження",
  future_work = "Перспективи подальших досліджень",

  # ==============================================================================
  # AI/LLM Specific Terms
  # ==============================================================================
  ai_related = "Пов'язано з AI",
  llm = "Великі мовні моделі (LLM)",
  generative_ai = "Генеративний AI",
  chatgpt = "ChatGPT",
  gpt = "GPT",
  automated_assessment = "Автоматизоване оцінювання",
  automated_grading = "Автоматизована перевірка",
  code_generation = "Генерація коду",
  programming_education = "Освіта програмування",

  # ==============================================================================
  # Action Labels
  # ==============================================================================
  show = "Показати",
  hide = "Сховати",
  filter = "Фільтрувати",
  search = "Пошук",
  download = "Завантажити",
  export = "Експортувати",
  view = "Переглянути",
  select = "Вибрати",

  # ==============================================================================
  # Messages
  # ==============================================================================
  loading = "Завантаження...",
  processing = "Обробка...",
  complete = "Завершено",
  error = "Помилка",
  warning = "Попередження",
  info = "Інформація",
  no_data = "Немає даних",
  not_available = "Недоступно"
)

# ==============================================================================
# Helper Functions
# ==============================================================================

# Get label by key
get_label <- function(key) {
  if (key %in% names(uk_labels)) {
    return(uk_labels[[key]])
  } else {
    warning(sprintf("Label not found for key: %s", key))
    return(key)
  }
}

# Get multiple labels
get_labels <- function(keys) {
  sapply(keys, get_label, USE.NAMES = FALSE)
}

# Apply Ukrainian labels to a data frame column names
apply_labels_to_df <- function(df, mapping) {
  # mapping is a named vector: c(old_name = "new_label_key")
  for (old_name in names(mapping)) {
    if (old_name %in% names(df)) {
      label_key <- mapping[old_name]
      new_name <- get_label(label_key)
      names(df)[names(df) == old_name] <- new_name
    }
  }
  return(df)
}

# Format number with Ukrainian thousand separator
format_number_ua <- function(x, digits = 0) {
  format(x, big.mark = " ", decimal.mark = ",", digits = digits, nsmall = digits)
}

# Format percentage for Ukrainian
format_percent_ua <- function(x, digits = 1) {
  paste0(format(x * 100, digits = digits, nsmall = digits, decimal.mark = ","), "%")
}

# ==============================================================================
# Formatted Text Functions
# ==============================================================================

# Create formatted table title
format_table_title <- function(title_key, n = NULL) {
  title <- get_label(title_key)
  if (!is.null(n)) {
    title <- sprintf("%s (Топ-%d)", title, n)
  }
  return(title)
}

# Create formatted plot title
format_plot_title <- function(title_key, period = NULL) {
  title <- get_label(title_key)
  if (!is.null(period)) {
    period_label <- get_label(period)
    title <- sprintf("%s: %s", title, period_label)
  }
  return(title)
}

# Create axis label
format_axis_label <- function(label_key, unit = NULL) {
  label <- get_label(label_key)
  if (!is.null(unit)) {
    label <- sprintf("%s (%s)", label, unit)
  }
  return(label)
}

# ==============================================================================
# Export
# ==============================================================================
cat("✓ Ukrainian labels loaded successfully\n")
cat(sprintf("  Total labels: %d\n", length(uk_labels)))

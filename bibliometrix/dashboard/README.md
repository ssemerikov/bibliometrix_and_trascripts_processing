# Interactive Bibliometric Analysis Dashboard

## Огляд

Інтерактивний веб-додаток для дослідження бібліометричних даних з 7 комплексними вкладками:

### 7 Інтерактивних вкладок:

1. **Огляд (Overview)** - Ключові метрики та загальна статистика
2. **Автори (Authors)** - Аналіз продуктивності та співпраці авторів
3. **Ключові слова (Keywords)** - Хмара слів, тренди, перспективні теми
4. **Джерела (Sources)** - Журнали та конференції, закон Бредфорда
5. **Мережі (Networks)** - Інтерактивна візуалізація 4 типів мереж
6. **Впливовість (Impact)** - Цитування та вплив публікацій
7. **Тренди (Trends)** - AI/LLM адопція, дослідницькі прогалини

## Запуск додатку

### Варіант 1: З R консолі

```r
# З директорії проекту
shiny::runApp("dashboard")
```

### Варіант 2: З командного рядка

```bash
cd /home/cc/claude_code/bibliometrix
Rscript -e "shiny::runApp('dashboard', port=3838)"
```

### Варіант 3: Прямий запуск

```r
# Запустити безпосередньо app.R
setwd("/home/cc/claude_code/bibliometrix/dashboard")
source("app.R")
```

## Вимоги

Всі необхідні пакети вже встановлені:

- shiny
- shinydashboard
- plotly
- DT
- visNetwork
- wordcloud2
- igraph

## Особливості

### Інтерактивність

- **Динамічні графіки** - Plotly дозволяє zoom, pan, hover
- **Інтерактивні таблиці** - Пошук, сортування, фільтрація
- **Інтерактивні мережі** - Drag, zoom, node selection
- **Хмара слів** - Word cloud з hover tooltips

### Український інтерфейс

- Всі заголовки, labels, tooltips українською
- Використання Ukrainian labels з `ukrainian_labels.R`

### Responsive Design

- Адаптивний до різних розмірів екрану
- Dashboard layout з sidebar navigation

## Структура даних

Dashboard автоматично завантажує:

- `M_clean.rds` - основний датасет (105 документів)
- `results_descriptive.rds` - описова статистика
- `results_author.rds` - аналіз авторів
- `results_thematic.rds` - тематичний аналіз
- `results_impact.rds` - аналіз впливовості
- `results_source.rds` - аналіз джерел
- `results_network.rds` - мережевий аналіз
- `results_gaps.rds` - дослідницькі прогалини

## Доступ до додатку

Після запуску dashboard буде доступний за адресою:

```
http://localhost:3838
```

або

```
http://127.0.0.1:3838
```

## Можливості кожної вкладки

### 1. Огляд
- Value boxes: Документи, Автори, Цитування, % AI
- Річна продукція (інтерактивний line chart)
- Розподіл за періодами (pie chart)
- AI/LLM gauge
- Типи документів (bar chart)

### 2. Автори
- Топ-15 продуктивних авторів (horizontal bar)
- Топ-15 цитованих авторів (horizontal bar)
- Інтерактивна таблиця авторів (top 50)
- Мережа співпраці (interactive network)

### 3. Ключові слова
- Word cloud (top 100 keywords)
- Топ-20 ключових слів (bar chart)
- Перспективні vs традиційні теми
- AI/LLM тренди за роками

### 4. Джерела
- Топ-15 джерел (bar chart)
- Зони Бредфорда (pie chart)
- Інтерактивна таблиця джерел

### 5. Мережі
- Вибір типу мережі (dropdown)
- Інтерактивна візуалізація (visNetwork)
- Статистика мережі (nodes, edges, density)
- Таблиця метрик (top 20 nodes)

### 6. Впливовість
- Топ-20 цитованих робіт (table)
- Розподіл цитувань (histogram)
- Тренди цитувань (line chart)
- Вплив за періодами (bar chart)

### 7. Тренди
- AI/LLM адопція (line chart)
- Дослідницькі прогалини (bar chart)
- Порівняння періодів (table)
- Рекомендації для досліджень (table)

## Налаштування

Для зміни порту:

```r
shiny::runApp("dashboard", port=YOUR_PORT)
```

Для доступу з інших пристроїв у мережі:

```r
shiny::runApp("dashboard", host="0.0.0.0", port=3838)
```

## Troubleshooting

### Помилка: "object not found"

Переконайтесь, що всі analysis modules виконані:

```bash
Rscript main.R
```

### Помилка: "package not found"

Встановіть відсутні пакети:

```r
source("R/00_setup.R")
```

### Dashboard не відкривається

Перевірте, чи порт 3838 не зайнятий:

```bash
lsof -i :3838
```

---

🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>

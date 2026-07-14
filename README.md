# IPL Analytics Dashboard 🏏📊

[![Python Version](https://img.shields.io/badge/Python-3.10%20%7C%203.11%20%7C%203.12-blue)](https://www.python.org/)
[![Database](https://img.shields.io/badge/Database-PostgreSQL%20%7C%20SQL%20Server-lightgrey)](https://www.postgresql.org/)
[![Power BI](https://img.shields.io/badge/BI-Microsoft%20Power%20BI-yellow)](https://powerbi.microsoft.com/)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

An enterprise-grade, end-to-end sports analytics and business intelligence solution. It ingests, cleans, models, and visualizes historical Indian Premier League (IPL) ball-by-ball datasets (295,000+ records) to deliver deep analytical insights on team performance, player matchups, match phases, and auction valuations.

Designed to be a portfolio-ready project demonstrating advanced expertise in **Data Engineering (Python ETL)**, **Database Architecture (SQL Star Schema & DDL/DML)**, and **Business Intelligence (Power BI Modeling, DAX, & UI/UX)**.

---

## 🏗️ Architecture & Workflow

The solution implements a classic three-tier data warehousing architecture:

```mermaid
flowchart TD
    subgraph Raw Data Layer
        A[Raw Cricsheet CSVs]
    end

    subgraph ETL & Processing Layer (Python)
        B[python/data_cleaning.py]
        C[python/feature_engineering.py]
        D[python/exploratory_analysis.py]
    end

    subgraph Data Warehouse Layer (SQL)
        E[(PostgreSQL Warehouse)]
        E_DDL[sql/create_database.sql]
        E_DML[sql/insert_data.sql]
        E_Queries[sql/business_queries.sql]
    end

    subgraph Visualization Layer (Power BI)
        F[Power Query Staging]
        G[DAX Calculation Model]
        H[Sleek Dark Theme Dashboard]
    end

    A --> B
    B -->|cleaned_matches.csv<br/>cleaned_deliveries.csv| C
    B --> D
    D -->|EDA Charts| Images[images/]
    B -->|Ingest| E
    E_DDL --> E
    E_DML --> E
    E_Queries --> E
    E -->|Direct Import| F
    F --> G
    G --> H
```

---

## 📂 Project Folder Structure

*   **[`dataset/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/dataset)**: Houses raw and processed CSV tables (`cleaned_matches.csv`, `cleaned_deliveries.csv`, and dimensional summaries).
*   **[`python/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/python)**: Script files containing ETL pipelines and statistical visualizations.
    *   **[`data_cleaning.py`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/python/data_cleaning.py)**: Row-type parsing, deduplication, data-type conversion, and team name normalization.
    *   **[`feature_engineering.py`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/python/feature_engineering.py)**: Complex aggregation for player metrics (Strike Rate, Economy, Averages).
    *   **[`exploratory_analysis.py`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/python/exploratory_analysis.py)**: Matplotlib and Seaborn statistical visualization engine.
*   **[`sql/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/sql)**: Database tier scripts.
    *   **[`create_database.sql`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/sql/create_database.sql)**: Star Schema DDL schema, primary/foreign constraints, and performance indexes.
    *   **[`insert_data.sql`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/sql/insert_data.sql)**: Ingestion script utilizing staging loading patterns.
    *   **[`business_queries.sql`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/sql/business_queries.sql)**: Comprehensive analytical query library (50+ queries).
*   **[`powerbi/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/powerbi)**: Visual dashboard assets, templates, and theme parameters.
*   **[`docs/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/docs)**: Documentation.
    *   **[`powerbi_guide.md`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/docs/powerbi_guide.md)**: Walkthrough, model architecture, DAX definitions, and interview questions.
*   **[`images/`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images)**: Location where all pipeline-generated charts are stored.

---

## 🛠️ Technology Stack

*   **Programming**: Python 3.10+
*   **Data Processing**: Pandas, NumPy
*   **Visualizations**: Matplotlib, Seaborn
*   **Database Engine**: PostgreSQL 12+ (Compatible with SQL Server / MySQL)
*   **Business Intelligence**: Microsoft Power BI Desktop
*   **Documentation**: Markdown, Mermaid.js

---

## 💻 Installation & How to Run

### 1. Environment Setup
Clone the repository and install the required dependencies:
```bash
git clone https://github.com/yourusername/IPL_Analytics_Dashboard.git
cd IPL_Analytics_Dashboard
pip install -r requirements.txt
```

### 2. Run the Data Pipeline
Execute the ETL and EDA scripts to clean the data and generate portfolio visualizations:
```bash
# Step A: Ingest and clean raw CSVs
python python/data_cleaning.py

# Step B: Calculate player aggregations
python python/feature_engineering.py

# Step C: Generate statistical charts
python python/exploratory_analysis.py
```

### 3. Load into PostgreSQL Data Warehouse
1. Open your SQL client (e.g., pgAdmin, psql) and connect to your server.
2. Create your database schema:
   ```sql
   \i sql/create_database.sql
   ```
3. Load the data using the ETL copying script:
   ```sql
   \i sql/insert_data.sql
   ```
4. Query the warehouse to extract sports insights:
   ```sql
   \i sql/business_queries.sql
   ```

### 4. Build the Power BI Dashboard
1. Open **Power BI Desktop**.
2. Click `View > Themes > Browse for themes` and select [`powerbi/theme.json`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/powerbi/theme.json) (or configure custom theme block from the guide).
3. Connect to the clean CSV exports inside `dataset/` or direct-import from your PostgreSQL instance.
4. Follow the step-by-step measures and layouts documented in [`docs/powerbi_guide.md`](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/docs/powerbi_guide.md).

---

## 📈 Dashboard Preview & Business Insights

Here are the key visualizations generated automatically by the Python pipeline, showcasing deep analytical findings:

### 1. Season-by-Season Evolution
Tracks how total runs scored and wickets fallen change per tournament year.
![Season Trends](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/season_runs_wickets_trend.png)
*   **Insight**: Run scoring shows a clear upward trend in later seasons, driven by the introduction of the "Impact Player" rule and more aggressive batting approaches.

### 2. Innings Score Distributions & Outliers
Box plot mapping the run distributions of batting innings for each franchise.
![Innings Distributions](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/team_innings_runs_outliers.png)
*   **Insight**: Top teams like Chennai Super Kings and Mumbai Indians display tighter interquartile ranges, indicating high consistency, whereas other teams show wider distributions with extreme low-score outliers.

### 3. Boundary Type Splits
Pie chart showing the distribution of boundary runs between 4s and 6s.
![Boundary Analysis](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/boundary_type_analysis.png)
*   **Insight**: Fours constitute the majority of boundary hits, representing a more risk-averse accumulation strategy, while sixes show a rising frequency in the Powerplay phase.

### 4. Game Phase Runs
Bar chart of the average runs scored by phase.
![Phase Analysis](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/powerplay_vs_death_overs.png)
*   **Insight**: While the Powerplay (Overs 1-6) provides an initial surge due to fielding restrictions, the Death Overs (Overs 16-20) represent the highest acceleration point with the highest run rate per over.

### 5. Top Batsmen & Bowlers
Individual leaderboard stats for matches.
````carousel
![Top Batsmen](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/top_batsmen.png)
<!-- slide -->
![Top Bowlers](file:///c:/Users/siddh/OneDrive/Desktop/IPL%20Analytics%20Dashboard/images/top_bowlers.png)
````

---

## 📝 Resume Highlights & Portfolio Impact
Add these impactful bullet points to your resume under Data Analyst/Data Engineer roles:
*   **End-to-End Analytics Pipeline**: Designed and implemented a Python ETL pipeline to ingest and clean 295,000+ records of historical cricket data, utilizing Pandas and NumPy to standardize team naming anomalies and impute missing runs.
*   **Relational Data Modeling**: Structured a relational Star Schema database (DDL/DML) in PostgreSQL with performance-optimizing indices, maintaining dimension tables for Venues, Teams, and Players, and a Fact table for ball-by-ball deliveries.
*   **Advanced SQL Querying**: Authored a repository of 50+ production-grade analytical SQL queries utilizing Window Functions (Ranking, Lag/Lead), CTEs, multi-table Joins, and Case statements to analyze complex situational match outcomes.
*   **Power BI BI Dashboard**: Formulated a sports-analytics Power BI dashboard employing advanced DAX measures (rolling averages, context transitions, custom strike/economy divisions) and modern UI/UX design rules to deliver interactive filters.

---

## 🔮 Future Scope
1.  **Real-Time Data Integration**: Hooking up the pipeline to scrape live match feeds (via APIs like Cricbuzz) to display in-play scorecards.
2.  **Predictive Modeling**: Incorporating machine learning models (Logistic Regression or XGBoost) to predict match-winning probabilities in real-time.
3.  **Player Recommendation Engine**: Building a clustering model (K-Means) to recommend specific players during mock auctions based on target team weak-zones.

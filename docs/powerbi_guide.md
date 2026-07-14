# Power BI Development & Interview Guide 📊

This document provides a step-by-step guide to building the IPL Analytics Dashboard in Power BI, including Power Query M transformations, advanced DAX measures, design principles, a JSON theme configuration, and 20+ typical interview questions.

---

## 1. Power Query M Transformations

Load the cleaned CSV files (`cleaned_matches.csv` and `cleaned_deliveries.csv`) into Power BI Desktop. Apply the following transformations using the Power Query Editor:

### A. Matches Query Transformations
1.  **Change Type**: Ensure `date` is set to **Date**, and `match_id`, `winner_runs`, and `winner_wickets` are **Whole Number**.
2.  **Add Custom Column - Toss Winner Won Match**:
    ```powerquery
    if [toss_winner] = [winner] then 1 else 0
    ```
    *(Rename this column to `is_toss_winner_winner` and set data type to Whole Number).*
3.  **Add Custom Column - Win Margin Type**:
    ```powerquery
    if [winner_runs] > 0 then "Runs" else if [winner_wickets] > 0 then "Wickets" else "Tie/No Result"
    ```

### B. Deliveries Query Transformations
1.  **Change Type**: Ensure `match_id`, `innings`, `runs_off_bat`, `extras`, `total_runs`, `wides`, `noballs`, `byes`, `legbyes`, `penalty`, `is_wicket` are **Whole Number**. Ensure `ball` is **Decimal Number**.
2.  **Add Custom Column - Boundary Runs**:
    ```powerquery
    if [runs_off_bat] = 4 or [runs_off_bat] = 6 then [runs_off_bat] else 0
    ```
    *(Rename this column to `boundary_runs` and set type to Whole Number).*
3.  **Add Custom Column - Over Number**:
    ```powerquery
    Number.IntegerDivide([ball], 1)
    ```
    *(Rename this column to `over_number` and set type to Whole Number).*
4.  **Add Custom Column - Game Phase**:
    ```powerquery
    if [over_number] < 6 then "Powerplay" else if [over_number] >= 15 then "Death Overs" else "Middle Overs"
    ```

---

## 2. Relational Star Schema Data Model

Set up relationships in the Power BI Model View:

```mermaid
classDiagram
    direction LR
    class Cleaned_Matches {
        +match_id (PK)
        +season
        +date
        +venue
        +city
        +team1
        +team2
        +toss_winner
        +toss_decision
        +winner
        +winner_runs
        +winner_wickets
        +player_of_match
    }
    class Cleaned_Deliveries {
        +delivery_id
        +match_id (FK)
        +innings
        +ball
        +batting_team
        +striker
        +non_striker
        +bowler
        +runs_off_bat
        +extras
        +total_runs
        +wides
        +noballs
        +byes
        +legbyes
        +penalty
        +wicket_type
        +player_dismissed
        +fielder
        +boundary_runs
        +over_number
        +game_phase
    }
    Cleaned_Matches "1" --> "*" Cleaned_Deliveries : match_id (One-to-Many)
```

---

## 3. DAX Calculations Measure Table

Create a blank table named `_Measures` and implement the following advanced DAX measures:

### A. KPI Cards & Totals
```dax
Total Matches = DISTINCTCOUNT(Cleaned_Matches[match_id])
```
```dax
Total Runs = SUM(Cleaned_Deliveries[total_runs])
```
```dax
Total Wickets = COUNTROWS(FILTER(Cleaned_Deliveries, Cleaned_Deliveries[is_wicket] = 1))
```
```dax
Highest Team Score = MAXX(SUMMARIZE(Cleaned_Deliveries, Cleaned_Deliveries[match_id], Cleaned_Deliveries[batting_team], "TeamRuns", SUM(Cleaned_Deliveries[total_runs])), [TeamRuns])
```

### B. Batsman Analytics Measures
```dax
Batsman Runs = SUM(Cleaned_Deliveries[runs_off_bat])
```
```dax
Balls Faced = CALCULATE(COUNTROWS(Cleaned_Deliveries), Cleaned_Deliveries[wides] = 0)
```
```dax
Batting Strike Rate = DIVIDE([Batsman Runs], [Balls Faced], 0) * 100
```
```dax
Batsman Dismissals = CALCULATE(COUNTROWS(Cleaned_Deliveries), Cleaned_Deliveries[player_dismissed] <> BLANK() && Cleaned_Deliveries[player_dismissed] = Cleaned_Deliveries[striker])
```
```dax
Batting Average = DIVIDE([Batsman Runs], IF([Batsman Dismissals] = 0, 1, [Batsman Dismissals]), 0)
```
```dax
Boundary Run Pct = DIVIDE(SUM(Cleaned_Deliveries[boundary_runs]), [Batsman Runs], 0) * 100
```

### C. Bowler Analytics Measures
```dax
Runs Conceded = SUMX(Cleaned_Deliveries, Cleaned_Deliveries[runs_off_bat] + Cleaned_Deliveries[wides] + Cleaned_Deliveries[noballs])
```
```dax
Legal Balls Bowled = CALCULATE(COUNTROWS(Cleaned_Deliveries), Cleaned_Deliveries[wides] = 0 && Cleaned_Deliveries[noballs] = 0)
```
```dax
Overs Bowled = DIVIDE([Legal Balls Bowled], 6, 0)
```
```dax
Bowler Wickets = CALCULATE(COUNTROWS(Cleaned_Deliveries), Cleaned_Deliveries[wicket_type] IN {"bowled", "caught", "caught and bowled", "lbw", "stumped", "hit wicket"})
```
```dax
Bowling Economy = DIVIDE([Runs Conceded], [Overs Bowled], 0)
```
```dax
Bowling Average = DIVIDE([Runs Conceded], [Bowler Wickets], 0)
```
```dax
Dot Balls = CALCULATE(COUNTROWS(Cleaned_Deliveries), Cleaned_Deliveries[total_runs] = 0)
```
```dax
Dot Ball Pct = DIVIDE([Dot Balls], COUNTROWS(Cleaned_Deliveries), 0) * 100
```

---

## 4. Visual Layout & Design Grid

For a professional sports-analytics look, use a **Dark Slate Theme** with neon highlight borders. Set up the canvas as follows:

| Visual Type | Configuration | Position/Purpose |
| :--- | :--- | :--- |
| **KPI Card (New)** | `Total Matches`, `Total Runs`, `Total Wickets`, `Highest Score` | Header strip for top metrics |
| **Slicers (Dropdown)** | `season`, `batting_team`, `venue` | Left panel filtering |
| **Line Chart** | X-Axis: `season`, Y-Axis: `Total Runs` & `Total Wickets` (dual axis) | Season performance trend |
| **Stacked Bar Chart** | Y-Axis: `striker`, X-Axis: `Batsman Runs` | Top 10 Run Scorers |
| **Stacked Bar Chart** | Y-Axis: `bowler`, X-Axis: `Bowler Wickets` | Top 10 Wicket Takers |
| **Donut Chart** | Legend: `game_phase`, Value: `Total Runs` | Phase analysis (Powerplay vs Middle vs Death) |
| **Scatter Chart** | X-Axis: `strike_rate`, Y-Axis: `Batting Average`, Details: `striker` | Batsman efficiency matrix |

---

## 5. Custom JSON Theme Template

Create a file named `theme.json` and import it into Power BI (`View > Themes > Browse for themes`):

```json
{
    "name": "Sleek Stadium Dark",
    "dataColors": ["#00a896", "#ff6f59", "#028090", "#f2545b", "#1f77b4", "#f4a261", "#e76f51", "#2ec4b6"],
    "background": "#0d1b2a",
    "foreground": "#e0e1dd",
    "tableAccent": "#00a896",
    "visualStyles": {
        "*": {
            "*": {
                "background": [{"show": true, "color": {"solid": {"color": "#1b263b"}}, "transparency": 0}],
                "border": [{"show": true, "color": {"solid": {"color": "#415a77"}}, "radius": 8}],
                "visualHeader": [{"show": true}]
            }
        }
    }
}
```

---

## 6. Interview Questions (DAX, Power Query & Modeling)

### Q1: What is Context Transition in DAX, and how does it affect calculations?
**Answer**: Context Transition occurs when a Row Context is transformed into a Filter Context. This typically happens when a measure is referenced inside a row-level iterator function (like `SUMX` or `FILTER`) or when utilizing the `CALCULATE` function. It forces the engine to evaluate the row as a filter list, affecting cumulative totals or averages if not managed correctly.

### Q2: How do you handle relationship ambiguities in a database schema like IPL matches where a player can be a striker, non-striker, or bowler?
**Answer**: In the Power BI relational engine, we create **inactive relationships** between `dim_players[player_id]` and the respective ID fields in the fact table (`fact_deliveries[striker_id]`, `fact_deliveries[bowler_id]`). In DAX, we selectively activate the correct relationship using the `USERELATIONSHIP` function within `CALCULATE`.

### Q3: What is the difference between Star Schema and Snowflake Schema? Why is Star Schema preferred in Power BI?
**Answer**: A Star Schema connects a central Fact table directly to flat, single-level Dimension tables. A Snowflake Schema normalizes dimension tables further into sub-dimensions (e.g. splitting Venue into Venue and City tables). Power BI prefers Star Schema because it minimizes relationship joins, optimizing processing memory and DAX execution speeds.

### Q4: How does Power Query's query folding work, and why is it important?
**Answer**: Query Folding is the ability of Power Query to convert M transformation steps into a single SQL statement that is executed directly on the source database server. This is critical for performance because it delegates heavy filtering and aggregations to the database engine rather than loading millions of raw records into the local desktop environment.

### Q5: How would you calculate a rolling average of runs over the last 5 matches using DAX?
**Answer**:
```dax
Rolling 5-Match Runs = 
VAR CurrentDate = SELECTEDVALUE(Cleaned_Matches[date])
VAR MatchWindow = 
    TOPN(
        5,
        FILTER(ALL(Cleaned_Matches), Cleaned_Matches[date] <= CurrentDate),
        Cleaned_Matches[date],
        DESC
    )
RETURN
    AVERAGEX(MatchWindow, [Total Runs])
```
This measure stores the current date, filters all preceding matches, uses `TOPN` to isolate the 5 most recent matches, and calculates their run average.

-- ============================================================================
-- IPL Analytics Database - Data Ingestion Script (ETL / DML)
-- Database Compatibility: PostgreSQL 12+
-- Author: Senior Sports Data Analyst & Data Engineer
-- ============================================================================

-- Since raw CSV files are processed and cleaned using Python, this script outlines 
-- the exact operations to load those clean CSV datasets into our relational tables.
-- In production, these commands can be wrapped inside an ETL orchestrator (Airflow/Prefect).

-- ----------------------------------------------------------------------------
-- 1. Create Staging Tables (Temporary storage for bulk loading)
-- ----------------------------------------------------------------------------
CREATE TEMP TABLE stage_matches (
    match_id INT,
    season VARCHAR(15),
    date DATE,
    venue VARCHAR(150),
    city VARCHAR(100),
    team1 VARCHAR(100),
    team2 VARCHAR(100),
    toss_winner VARCHAR(100),
    toss_decision VARCHAR(10),
    winner VARCHAR(100),
    winner_runs INT,
    winner_wickets INT,
    player_of_match VARCHAR(100)
);

CREATE TEMP TABLE stage_deliveries (
    match_id INT,
    innings INT,
    ball DECIMAL(3, 1),
    batting_team VARCHAR(100),
    striker VARCHAR(100),
    non_striker VARCHAR(100),
    bowler VARCHAR(100),
    runs_off_bat INT,
    extras INT,
    wides INT,
    noballs INT,
    byes INT,
    legbyes INT,
    penalty INT,
    wicket_type VARCHAR(50),
    player_dismissed VARCHAR(100),
    fielder VARCHAR(100),
    total_runs INT,
    is_wicket INT
);

-- ----------------------------------------------------------------------------
-- 2. Ingest CSV Data into Staging Tables (Paths point to cleaned exports)
-- ----------------------------------------------------------------------------
-- NOTE: Execute these copy commands in your local PostgreSQL shell. 
-- Adjust paths relative to your local database environment.

-- COPY stage_matches FROM 'C:\Users\siddh\OneDrive\Desktop\IPL Analytics Dashboard\dataset\cleaned_matches.csv' WITH (FORMAT csv, HEADER true, ENCODING 'utf-8');
-- COPY stage_deliveries FROM 'C:\Users\siddh\OneDrive\Desktop\IPL Analytics Dashboard\dataset\cleaned_deliveries.csv' WITH (FORMAT csv, HEADER true, ENCODING 'utf-8');

-- ----------------------------------------------------------------------------
-- 3. Populate Dimensions (Derive unique records from staging tables)
-- ----------------------------------------------------------------------------

-- Populate dim_venues
INSERT INTO dim_venues (venue_name, city)
SELECT DISTINCT venue, city FROM stage_matches
ON CONFLICT (venue_name) DO NOTHING;

-- Populate dim_teams
INSERT INTO dim_teams (team_name)
SELECT DISTINCT team1 FROM stage_matches
UNION
SELECT DISTINCT team2 FROM stage_matches
ON CONFLICT (team_name) DO NOTHING;

-- Populate dim_players
INSERT INTO dim_players (player_name)
SELECT DISTINCT striker FROM stage_deliveries
UNION
SELECT DISTINCT non_striker FROM stage_deliveries
UNION
SELECT DISTINCT bowler FROM stage_deliveries
UNION
SELECT DISTINCT player_dismissed FROM stage_deliveries WHERE player_dismissed IS NOT NULL
UNION
SELECT DISTINCT fielder FROM stage_deliveries WHERE fielder IS NOT NULL
UNION
SELECT DISTINCT player_of_match FROM stage_matches WHERE player_of_match IS NOT NULL
ON CONFLICT (player_name) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 4. Populate dim_matches (Maps textual values to dim IDs)
-- ----------------------------------------------------------------------------
INSERT INTO dim_matches (
    match_id, season, date, venue_id, team1_id, team2_id, 
    toss_winner_id, toss_decision, winner_id, winner_runs, winner_wickets, player_of_match_id
)
SELECT 
    m.match_id,
    m.season,
    m.date,
    v.venue_id,
    t1.team_id AS team1_id,
    t2.team_id AS team2_id,
    tw.team_id AS toss_winner_id,
    m.toss_decision,
    wn.team_id AS winner_id,
    m.winner_runs,
    m.winner_wickets,
    p.player_id AS player_of_match_id
FROM stage_matches m
JOIN dim_venues v ON m.venue = v.venue_name
JOIN dim_teams t1 ON m.team1 = t1.team_name
JOIN dim_teams t2 ON m.team2 = t2.team_name
LEFT JOIN dim_teams tw ON m.toss_winner = tw.team_name
LEFT JOIN dim_teams wn ON m.winner = wn.team_name
LEFT JOIN dim_players p ON m.player_of_match = p.player_name;

-- ----------------------------------------------------------------------------
-- 5. Populate fact_deliveries (Maps textual values to dim IDs)
-- ----------------------------------------------------------------------------
INSERT INTO fact_deliveries (
    match_id, innings, ball, batting_team_id, bowling_team_id, 
    striker_id, non_striker_id, bowler_id, runs_off_bat, extras, 
    total_runs, wides, noballs, byes, legbyes, penalty, wicket_type, player_dismissed_id, fielder_id
)
SELECT 
    d.match_id,
    d.innings,
    d.ball,
    bt.team_id AS batting_team_id,
    blt.team_id AS bowling_team_id,
    s.player_id AS striker_id,
    ns.player_id AS non_striker_id,
    b.player_id AS bowler_id,
    d.runs_off_bat,
    d.extras,
    d.total_runs,
    d.wides,
    d.noballs,
    d.byes,
    d.legbyes,
    d.penalty,
    d.wicket_type,
    pd.player_id AS player_dismissed_id,
    f.player_id AS fielder_id
FROM stage_deliveries d
JOIN dim_teams bt ON d.batting_team = bt.team_name
JOIN dim_teams blt ON d.bowling_team = blt.team_name
JOIN dim_players s ON d.striker = s.player_name
JOIN dim_players ns ON d.non_striker = ns.player_name
JOIN dim_players b ON d.bowler = b.player_name
LEFT JOIN dim_players pd ON d.player_dismissed = pd.player_name
LEFT JOIN dim_players f ON d.fielder = f.player_name;

-- Clean up staging tables
DROP TABLE stage_matches;
DROP TABLE stage_deliveries;

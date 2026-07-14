-- ============================================================================
-- IPL Analytics Database Schema (Star Schema)
-- Database Compatibility: PostgreSQL 12+
-- Author: Senior Sports Data Analyst & Data Engineer
-- ============================================================================

-- Drop existing tables to ensure clean initialization (for development environments)
DROP TABLE IF EXISTS fact_deliveries CASCADE;
DROP TABLE IF EXISTS dim_matches CASCADE;
DROP TABLE IF EXISTS dim_players CASCADE;
DROP TABLE IF EXISTS dim_teams CASCADE;
DROP TABLE IF EXISTS dim_venues CASCADE;

-- ----------------------------------------------------------------------------
-- 1. Dimension: Venues
-- ----------------------------------------------------------------------------
CREATE TABLE dim_venues (
    venue_id SERIAL PRIMARY KEY,
    venue_name VARCHAR(150) NOT NULL UNIQUE,
    city VARCHAR(100) DEFAULT 'Unknown'
);

-- ----------------------------------------------------------------------------
-- 2. Dimension: Teams
-- ----------------------------------------------------------------------------
CREATE TABLE dim_teams (
    team_id SERIAL PRIMARY KEY,
    team_name VARCHAR(100) NOT NULL UNIQUE
);

-- ----------------------------------------------------------------------------
-- 3. Dimension: Players
-- ----------------------------------------------------------------------------
CREATE TABLE dim_players (
    player_id SERIAL PRIMARY KEY,
    player_name VARCHAR(100) NOT NULL UNIQUE
);

-- ----------------------------------------------------------------------------
-- 4. Dimension: Matches
-- ----------------------------------------------------------------------------
CREATE TABLE dim_matches (
    match_id INT PRIMARY KEY,
    season VARCHAR(15) NOT NULL,
    date DATE NOT NULL,
    venue_id INT REFERENCES dim_venues(venue_id),
    team1_id INT REFERENCES dim_teams(team_id),
    team2_id INT REFERENCES dim_teams(team_id),
    toss_winner_id INT REFERENCES dim_teams(team_id),
    toss_decision VARCHAR(10) CHECK (toss_decision IN ('bat', 'field')),
    winner_id INT REFERENCES dim_teams(team_id),
    winner_runs INT DEFAULT 0,
    winner_wickets INT DEFAULT 0,
    player_of_match_id INT REFERENCES dim_players(player_id)
);

-- ----------------------------------------------------------------------------
-- 5. Fact Table: Deliveries (Ball-by-ball granularity)
-- ----------------------------------------------------------------------------
CREATE TABLE fact_deliveries (
    delivery_id BIGSERIAL PRIMARY KEY,
    match_id INT REFERENCES dim_matches(match_id) ON DELETE CASCADE,
    innings INT NOT NULL CHECK (innings IN (1, 2, 3, 4)),
    ball DECIMAL(3, 1) NOT NULL,
    batting_team_id INT REFERENCES dim_teams(team_id),
    bowling_team_id INT REFERENCES dim_teams(team_id),
    striker_id INT REFERENCES dim_players(player_id),
    non_striker_id INT REFERENCES dim_players(player_id),
    bowler_id INT REFERENCES dim_players(player_id),
    runs_off_bat INT NOT NULL DEFAULT 0,
    extras INT NOT NULL DEFAULT 0,
    total_runs INT NOT NULL DEFAULT 0,
    wides INT NOT NULL DEFAULT 0,
    noballs INT NOT NULL DEFAULT 0,
    byes INT NOT NULL DEFAULT 0,
    legbyes INT NOT NULL DEFAULT 0,
    penalty INT NOT NULL DEFAULT 0,
    wicket_type VARCHAR(50),
    player_dismissed_id INT REFERENCES dim_players(player_id),
    fielder_id INT REFERENCES dim_players(player_id)
);

-- ----------------------------------------------------------------------------
-- 6. Performance Optimization: Indexes
-- ----------------------------------------------------------------------------

-- Indexes on Dim Matches for fast temporal and team filters
CREATE INDEX idx_matches_season ON dim_matches(season);
CREATE INDEX idx_matches_date ON dim_matches(date);
CREATE INDEX idx_matches_winner_id ON dim_matches(winner_id);

-- Indexes on Fact Deliveries for aggregate sports analytics (Partitioning keys candidates)
CREATE INDEX idx_deliveries_match_id ON fact_deliveries(match_id);
CREATE INDEX idx_deliveries_innings ON fact_deliveries(innings);
CREATE INDEX idx_deliveries_striker_id ON fact_deliveries(striker_id);
CREATE INDEX idx_deliveries_bowler_id ON fact_deliveries(bowler_id);
CREATE INDEX idx_deliveries_batting_team ON fact_deliveries(batting_team_id);
CREATE INDEX idx_deliveries_bowling_team ON fact_deliveries(bowling_team_id);
CREATE INDEX idx_deliveries_runs_wickets ON fact_deliveries(runs_off_bat, wicket_type);

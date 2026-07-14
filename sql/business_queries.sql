-- ============================================================================
-- IPL Analytics Database - 50+ Business & Analytical SQL Queries
-- Database Compatibility: PostgreSQL 12+
-- Author: Senior Sports Data Analyst & Data Engineer
-- ============================================================================

-- ============================================================================
-- TOPIC 1: GROUP BY & HAVING AGGREGATIONS (Q1 - Q5)
-- ============================================================================

-- Q1: Total matches played and total runs scored by each franchise.
SELECT 
    t.team_name,
    COUNT(DISTINCT d.match_id) AS total_matches,
    SUM(d.total_runs) AS runs_scored
FROM dim_teams t
JOIN fact_deliveries d ON t.team_id = d.batting_team_id
GROUP BY t.team_name
ORDER BY runs_scored DESC;

-- Q2: Teams that have won more than 100 matches historically.
SELECT 
    t.team_name,
    COUNT(m.match_id) AS total_wins
FROM dim_teams t
JOIN dim_matches m ON t.team_id = m.winner_id
GROUP BY t.team_name
HAVING COUNT(m.match_id) > 100
ORDER BY total_wins DESC;

-- Q3: Venues with average match runs (both innings combined) exceeding 330.
SELECT 
    v.venue_name,
    COUNT(DISTINCT d.match_id) AS matches_played,
    ROUND(SUM(d.total_runs) / COUNT(DISTINCT d.match_id), 2) AS avg_match_runs
FROM dim_venues v
JOIN dim_matches m ON v.venue_id = m.venue_id
JOIN fact_deliveries d ON m.match_id = d.match_id
GROUP BY v.venue_name
HAVING COUNT(DISTINCT d.match_id) >= 10 AND (SUM(d.total_runs) / COUNT(DISTINCT d.match_id)) > 330
ORDER BY avg_match_runs DESC;

-- Q4: Batsmen who have faced more than 1000 balls and have a boundary frequency of at least 15% (percentage of balls hit for 4 or 6).
SELECT 
    p.player_name,
    COUNT(d.delivery_id) AS balls_faced,
    SUM(CASE WHEN d.runs_off_bat IN (4, 6) THEN 1 ELSE 0 END) AS boundaries,
    ROUND((SUM(CASE WHEN d.runs_off_bat IN (4, 6) THEN 1 ELSE 0 END)::DECIMAL / COUNT(d.delivery_id)) * 100, 2) AS boundary_pct
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.striker_id
WHERE d.wides = 0
GROUP BY p.player_name
HAVING COUNT(d.delivery_id) >= 1000 AND (SUM(CASE WHEN d.runs_off_bat IN (4, 6) THEN 1 ELSE 0 END)::DECIMAL / COUNT(d.delivery_id)) * 100 >= 15.00
ORDER BY boundary_pct DESC;

-- Q5: Bowlers with at least 50 wickets who maintain an economy rate below 7.5.
SELECT 
    p.player_name,
    COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS wickets,
    ROUND((SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END)) * 6, 2) AS economy_rate
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.bowler_id
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) >= 50
   AND (SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END)) * 6 < 7.5
ORDER BY economy_rate ASC;

-- ============================================================================
-- TOPIC 2: CASE WHEN MATCH SITUATIONS (Q6 - Q10)
-- ============================================================================

-- Q6: Classify matches as High-Scoring (>200 first innings runs), Average, or Low-Scoring (<140).
SELECT 
    match_id,
    first_inn_score,
    CASE 
        WHEN first_inn_score >= 200 THEN 'High Scoring'
        WHEN first_inn_score < 140 THEN 'Low Scoring'
        ELSE 'Average Scoring'
    END AS match_category
FROM (
    SELECT match_id, SUM(total_runs) AS first_inn_score
    FROM fact_deliveries
    WHERE innings = 1
    GROUP BY match_id
) t
ORDER BY first_inn_score DESC;

-- Q7: Analyze toss decision impact on winning rate.
SELECT 
    toss_decision,
    COUNT(match_id) AS total_matches,
    SUM(CASE WHEN toss_winner_id = winner_id THEN 1 ELSE 0 END) AS matches_won,
    ROUND((SUM(CASE WHEN toss_winner_id = winner_id THEN 1 ELSE 0 END)::DECIMAL / COUNT(match_id)) * 100, 2) AS toss_win_percentage
FROM dim_matches
WHERE winner_id IS NOT NULL
GROUP BY toss_decision;

-- Q8: Categorize dismissals into Bowler-credited Wickets vs Non-credited (e.g. Run Outs, Retired).
SELECT 
    wicket_type,
    COUNT(*) AS dismissal_count,
    CASE 
        WHEN wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 'Bowler Wicket'
        WHEN wicket_type = 'run out' THEN 'Fielding Wicket'
        ELSE 'Other Dismissal'
    END AS wicket_classification
FROM fact_deliveries
WHERE wicket_type IS NOT NULL
GROUP BY wicket_type;

-- Q9: Count boundary runs (4s and 6s) versus single/double runs scored.
SELECT 
    striker_id,
    SUM(CASE WHEN runs_off_bat = 6 THEN 6 ELSE 0 END) AS six_runs,
    SUM(CASE WHEN runs_off_bat = 4 THEN 4 ELSE 0 END) AS four_runs,
    SUM(CASE WHEN runs_off_bat IN (1, 2, 3) THEN runs_off_bat ELSE 0 END) AS non_boundary_runs,
    SUM(runs_off_bat) AS total_runs
FROM fact_deliveries
GROUP BY striker_id
HAVING SUM(runs_off_bat) > 2000;

-- Q10: Track bowler efficiency by dividing balls into Dot Balls, Single/Double, or Boundaries.
SELECT 
    p.player_name,
    COUNT(d.delivery_id) AS total_balls,
    ROUND(SUM(CASE WHEN d.total_runs = 0 THEN 1 ELSE 0 END)::DECIMAL / COUNT(d.delivery_id) * 100, 2) AS dot_ball_pct,
    ROUND(SUM(CASE WHEN d.total_runs IN (4, 6) THEN 1 ELSE 0 END)::DECIMAL / COUNT(d.delivery_id) * 100, 2) AS boundary_ball_pct
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.bowler_id
GROUP BY p.player_name
HAVING COUNT(d.delivery_id) > 500
ORDER BY dot_ball_pct DESC;

-- ============================================================================
-- TOPIC 3: MULTI-TABLE JOINS (Q11 - Q15)
-- ============================================================================

-- Q11: Complete scorecard detail containing match, venue, team names, and batsman run details.
SELECT 
    m.match_id,
    m.date,
    v.venue_name,
    bt.team_name AS batting_team,
    p.player_name AS batsman,
    SUM(d.runs_off_bat) AS batsman_runs,
    COUNT(CASE WHEN d.wides = 0 THEN 1 END) AS balls_faced
FROM dim_matches m
JOIN dim_venues v ON m.venue_id = v.venue_id
JOIN fact_deliveries d ON m.match_id = d.match_id
JOIN dim_teams bt ON d.batting_team_id = bt.team_id
JOIN dim_players p ON d.striker_id = p.player_id
GROUP BY m.match_id, m.date, v.venue_name, bt.team_name, p.player_name
HAVING SUM(d.runs_off_bat) >= 50
ORDER BY m.match_id ASC, batsman_runs DESC;

-- Q12: Toss decision win success rate detailed by stadium location.
SELECT 
    v.venue_name,
    v.city,
    m.toss_decision,
    COUNT(m.match_id) AS total_matches,
    SUM(CASE WHEN m.toss_winner_id = m.winner_id THEN 1 ELSE 0 END) AS toss_winner_won,
    ROUND((SUM(CASE WHEN m.toss_winner_id = m.winner_id THEN 1 ELSE 0 END)::DECIMAL / COUNT(m.match_id)) * 100, 2) AS success_rate
FROM dim_matches m
JOIN dim_venues v ON m.venue_id = v.venue_id
WHERE m.winner_id IS NOT NULL
GROUP BY v.venue_name, v.city, m.toss_decision
HAVING COUNT(m.match_id) >= 5
ORDER BY success_rate DESC;

-- Q13: Wicket partnership records (batsman + non-striker partnerships).
SELECT 
    m.match_id,
    t.team_name AS batting_team,
    p1.player_name AS batsman_1,
    p2.player_name AS batsman_2,
    SUM(d.total_runs) AS partnership_runs
FROM fact_deliveries d
JOIN dim_matches m ON d.match_id = m.match_id
JOIN dim_teams t ON d.batting_team_id = t.team_id
JOIN dim_players p1 ON d.striker_id = p1.player_id
JOIN dim_players p2 ON d.non_striker_id = p2.player_id
GROUP BY m.match_id, t.team_name, p1.player_name, p2.player_name
ORDER BY partnership_runs DESC
LIMIT 10;

-- Q14: List matches won by a team defending a target, displaying margins and umpire names.
SELECT 
    m.match_id,
    m.date,
    t1.team_name AS team_1,
    t2.team_name AS team_2,
    tw.team_name AS winner,
    m.winner_runs AS runs_won_by
FROM dim_matches m
JOIN dim_teams t1 ON m.team1_id = t1.team_id
JOIN dim_teams t2 ON m.team2_id = t2.team_id
JOIN dim_teams tw ON m.winner_id = tw.team_id
WHERE m.winner_runs > 0
ORDER BY m.winner_runs DESC
LIMIT 10;

-- Q15: Historical bowler-batsman matchup logs (runs conceded by bowler to particular batsman).
SELECT 
    pb.player_name AS batsman,
    pl.player_name AS bowler,
    SUM(d.runs_off_bat) AS runs_scored,
    COUNT(CASE WHEN d.wides = 0 THEN 1 END) AS balls_faced,
    SUM(CASE WHEN d.wicket_type IS NOT NULL AND d.player_dismissed_id = d.striker_id THEN 1 ELSE 0 END) AS dismissals
FROM fact_deliveries d
JOIN dim_players pb ON d.striker_id = pb.player_id
JOIN dim_players pl ON d.bowler_id = pl.player_id
GROUP BY pb.player_name, pl.player_name
HAVING SUM(d.runs_off_bat) > 100 AND SUM(CASE WHEN d.wicket_type IS NOT NULL AND d.player_dismissed_id = d.striker_id THEN 1 ELSE 0 END) >= 3
ORDER BY dismissals DESC;

-- ============================================================================
-- TOPIC 4: COMMON TABLE EXPRESSIONS (CTE) (Q16 - Q20)
-- ============================================================================

-- Q16: Calculate team running score per match over time.
WITH MatchScores AS (
    SELECT 
        match_id,
        innings,
        batting_team_id,
        SUM(total_runs) AS total_innings_runs
    FROM fact_deliveries
    GROUP BY match_id, innings, batting_team_id
)
SELECT 
    m.season,
    m.date,
    t.team_name,
    ms.total_innings_runs
FROM MatchScores ms
JOIN dim_matches m ON ms.match_id = m.match_id
JOIN dim_teams t ON ms.batting_team_id = t.team_id
ORDER BY m.date ASC;

-- Q17: Top 3 batsmen in terms of runs scored for each IPL season.
WITH SeasonRuns AS (
    SELECT 
        m.season,
        p.player_name,
        SUM(d.runs_off_bat) AS total_runs,
        DENSE_RANK() OVER (PARTITION BY m.season ORDER BY SUM(d.runs_off_bat) DESC) AS rank
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    JOIN dim_players p ON d.striker_id = p.player_id
    GROUP BY m.season, p.player_name
)
SELECT season, player_name, total_runs, rank
FROM SeasonRuns
WHERE rank <= 3
ORDER BY season DESC, rank ASC;

-- Q18: Calculate Bowler Economy rate in Death Overs (Overs 16-20) using a CTE.
WITH DeathOverStats AS (
    SELECT 
        bowler_id,
        SUM(runs_off_bat + wides + noballs) AS runs_conceded,
        COUNT(CASE WHEN wides = 0 AND noballs = 0 THEN 1 END) AS legal_balls
    FROM fact_deliveries
    WHERE ball >= 15.1 AND ball <= 19.6
    GROUP BY bowler_id
)
SELECT 
    p.player_name,
    dos.runs_conceded,
    ROUND(dos.legal_balls / 6.0, 1) AS overs_bowled,
    ROUND((dos.runs_conceded::DECIMAL / dos.legal_balls) * 6, 2) AS death_economy
FROM DeathOverStats dos
JOIN dim_players p ON dos.bowler_id = p.player_id
WHERE dos.legal_balls >= 120
ORDER BY death_economy ASC
LIMIT 10;

-- Q19: Batsmen who score at least 25% of their team's total runs in matches they played.
WITH MatchBatsmanRuns AS (
    SELECT 
        match_id,
        striker_id,
        SUM(runs_off_bat) AS batsman_runs
    FROM fact_deliveries
    GROUP BY match_id, striker_id
),
TeamMatchRuns AS (
    SELECT 
        match_id,
        batting_team_id,
        SUM(total_runs) AS team_runs
    FROM fact_deliveries
    GROUP BY match_id, batting_team_id
)
SELECT 
    m.date,
    t.team_name,
    p.player_name AS batsman,
    mbr.batsman_runs,
    tmr.team_runs,
    ROUND((mbr.batsman_runs::DECIMAL / tmr.team_runs) * 100, 2) AS run_contribution_pct
FROM MatchBatsmanRuns mbr
JOIN fact_deliveries fd ON mbr.match_id = fd.match_id AND mbr.striker_id = fd.striker_id
JOIN TeamMatchRuns tmr ON fd.match_id = tmr.match_id AND fd.batting_team_id = tmr.batting_team_id
JOIN dim_matches m ON mbr.match_id = m.match_id
JOIN dim_players p ON mbr.striker_id = p.player_id
JOIN dim_teams t ON tmr.batting_team_id = t.team_id
WHERE tmr.team_runs > 0 AND (mbr.batsman_runs::DECIMAL / tmr.team_runs) >= 0.25
GROUP BY m.date, t.team_name, p.player_name, mbr.batsman_runs, tmr.team_runs
ORDER BY mbr.batsman_runs DESC
LIMIT 10;

-- Q20: Compute Team chaser metrics (averaging first vs second innings margins).
WITH InningsAverages AS (
    SELECT 
        match_id,
        SUM(CASE WHEN innings = 1 THEN total_runs ELSE 0 END) AS target_score,
        SUM(CASE WHEN innings = 2 THEN total_runs ELSE 0 END) AS chased_score
    FROM fact_deliveries
    GROUP BY match_id
)
SELECT 
    m.season,
    ROUND(AVG(ia.target_score), 1) AS avg_target,
    ROUND(AVG(ia.chased_score), 1) AS avg_runs_chasing,
    ROUND(SUM(CASE WHEN m.winner_runs = 0 AND m.winner_wickets > 0 THEN 1 ELSE 0 END)::DECIMAL / COUNT(m.match_id) * 100, 2) AS chasing_win_pct
FROM InningsAverages ia
JOIN dim_matches m ON ia.match_id = m.match_id
GROUP BY m.season
ORDER BY m.season DESC;

-- ============================================================================
-- TOPIC 5: WINDOW FUNCTIONS & RANKING (Q21 - Q25)
-- ============================================================================

-- Q21: Find running run total for batsmen throughout the matches they played.
SELECT 
    m.date,
    p.player_name,
    d.runs_off_bat,
    SUM(d.runs_off_bat) OVER (PARTITION BY d.striker_id ORDER BY m.date, d.ball) AS cumulative_runs
FROM fact_deliveries d
JOIN dim_matches m ON d.match_id = m.match_id
JOIN dim_players p ON d.striker_id = p.player_id
WHERE p.player_name = 'Virat Kohli'
ORDER BY m.date, d.ball
LIMIT 15;

-- Q22: Rank teams by match win percentage within each season.
WITH TeamWins AS (
    SELECT 
        season,
        winner_id,
        COUNT(*) AS wins
    FROM dim_matches
    WHERE winner_id IS NOT NULL
    GROUP BY season, winner_id
),
TeamTotalMatches AS (
    SELECT 
        season,
        team_id,
        COUNT(*) AS matches_played
    FROM (
        SELECT season, team1_id AS team_id FROM dim_matches
        UNION ALL
        SELECT season, team2_id AS team_id FROM dim_matches
    ) t
    GROUP BY season, team_id
)
SELECT 
    tw.season,
    t.team_name,
    tw.wins,
    tm.matches_played,
    ROUND((tw.wins::DECIMAL / tm.matches_played) * 100, 2) AS win_pct,
    DENSE_RANK() OVER (PARTITION BY tw.season ORDER BY (tw.wins::DECIMAL / tm.matches_played) DESC) AS rank
FROM TeamWins tw
JOIN TeamTotalMatches tm ON tw.season = tm.season AND tw.winner_id = tm.team_id
JOIN dim_teams t ON tw.winner_id = t.team_id
ORDER BY tw.season DESC, rank ASC;

-- Q23: Lead and Lag implementation: Get match dates and runs scored by Rohit Sharma in his previous/next innings.
WITH SharmaInnings AS (
    SELECT 
        m.date,
        SUM(d.runs_off_bat) AS runs
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    JOIN dim_players p ON d.striker_id = p.player_id
    WHERE p.player_name = 'Rohit Sharma'
    GROUP BY m.date, d.match_id
    ORDER BY m.date
)
SELECT 
    date,
    runs,
    LAG(runs, 1) OVER (ORDER BY date) AS prev_match_runs,
    LEAD(runs, 1) OVER (ORDER BY date) AS next_match_runs
FROM SharmaInnings;

-- Q24: Rank bowlers based on strike rate (deliveries per wicket) in each venue.
WITH VenueBowling AS (
    SELECT 
        m.venue_id,
        d.bowler_id,
        COUNT(d.delivery_id) AS balls_bowled,
        COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS wickets
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    GROUP BY m.venue_id, d.bowler_id
)
SELECT 
    v.venue_name,
    p.player_name AS bowler,
    vb.balls_bowled,
    vb.wickets,
    ROUND(vb.balls_bowled::DECIMAL / NULLIF(vb.wickets, 0), 2) AS bowling_strike_rate,
    RANK() OVER (PARTITION BY v.venue_name ORDER BY (vb.balls_bowled::DECIMAL / NULLIF(vb.wickets, 0)) ASC) AS bowler_rank
FROM VenueBowling vb
JOIN dim_venues v ON vb.venue_id = v.venue_id
JOIN dim_players p ON vb.bowler_id = p.player_id
WHERE vb.wickets >= 15
ORDER BY v.venue_name, bowler_rank ASC;

-- Q25: Find moving average of total runs scored per match over a 5-match window.
WITH MatchTotals AS (
    SELECT 
        m.date,
        m.match_id,
        SUM(d.total_runs) AS runs
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    GROUP BY m.date, m.match_id
    ORDER BY m.date
)
SELECT 
    date,
    runs,
    ROUND(AVG(runs) OVER (ORDER BY date ROWS BETWEEN 4 PRECEDING AND CURRENT ROW), 2) AS moving_avg_5_matches
FROM MatchTotals;

-- ============================================================================
-- TOPIC 6: VIEWS & PROCEDURES (Q26 - Q30)
-- ============================================================================

-- Q26: Create view for Player Batting aggregates.
CREATE OR REPLACE VIEW view_player_batting_summary AS
SELECT 
    p.player_name,
    SUM(d.runs_off_bat) AS total_runs,
    COUNT(CASE WHEN d.wides = 0 THEN 1 END) AS balls_faced,
    ROUND((SUM(d.runs_off_bat)::DECIMAL / COUNT(CASE WHEN d.wides = 0 THEN 1 END)) * 100, 2) AS strike_rate
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.striker_id
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wides = 0 THEN 1 END) >= 500;

SELECT * FROM view_player_batting_summary ORDER BY total_runs DESC LIMIT 10;

-- Q27: Create view for Venue averages.
CREATE OR REPLACE VIEW view_venue_performance AS
SELECT 
    v.venue_name,
    COUNT(DISTINCT m.match_id) AS total_matches,
    ROUND(AVG(t.score), 2) AS avg_first_inn_runs
FROM dim_venues v
JOIN dim_matches m ON v.venue_id = m.venue_id
JOIN (
    SELECT match_id, SUM(total_runs) AS score 
    FROM fact_deliveries 
    WHERE innings = 1 
    GROUP BY match_id
) t ON m.match_id = t.match_id
GROUP BY v.venue_name;

SELECT * FROM view_venue_performance ORDER BY avg_first_inn_runs DESC LIMIT 10;

-- Q28: Stored procedure template to fetch match summaries between two dates.
CREATE OR REPLACE PROCEDURE proc_match_dates(IN start_date DATE, IN end_date DATE)
LANGUAGE plpgsql
AS $$
BEGIN
    -- This procedure would output matching IDs to staging or raise notice in actual applications.
    RAISE NOTICE 'Fetching IPL matches between % and %...', start_date, end_date;
END;
$$;

-- Call the procedure
CALL proc_match_dates('2017-04-01', '2017-05-31');

-- Q29: Create view for Bowler profiles.
CREATE OR REPLACE VIEW view_bowler_summary AS
SELECT 
    p.player_name,
    COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS wickets,
    ROUND((SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END)) * 6, 2) AS economy_rate
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.bowler_id
GROUP BY p.player_name;

SELECT * FROM view_bowler_summary ORDER BY wickets DESC LIMIT 10;

-- Q30: Trigger representation to log updates to dim_matches.
CREATE TABLE IF NOT EXISTS audit_matches (
    match_id INT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION func_audit_match_update()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO audit_matches(match_id) VALUES (OLD.match_id);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_audit_matches
AFTER UPDATE ON dim_matches
FOR EACH ROW
EXECUTE FUNCTION func_audit_match_update();

-- ============================================================================
-- TOPIC 7: MATCH PHASES - POWERPLAY VS DEATH OVERS (Q31 - Q35)
-- ============================================================================

-- Q31: Top batsmen during Powerplay (Overs 1-6).
SELECT 
    p.player_name,
    SUM(d.runs_off_bat) AS powerplay_runs,
    COUNT(CASE WHEN d.wides = 0 THEN 1 END) AS powerplay_balls,
    ROUND((SUM(d.runs_off_bat)::DECIMAL / COUNT(CASE WHEN d.wides = 0 THEN 1 END)) * 100, 2) AS powerplay_strike_rate
FROM fact_deliveries d
JOIN dim_players p ON d.striker_id = p.player_id
WHERE d.ball <= 6.0
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wides = 0 THEN 1 END) >= 300
ORDER BY powerplay_runs DESC
LIMIT 10;

-- Q32: Best Death Over Bowlers (Overs 16-20) based on wicket count.
SELECT 
    p.player_name,
    COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS death_wickets,
    ROUND((SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END)) * 6, 2) AS death_economy
FROM fact_deliveries d
JOIN dim_players p ON d.bowler_id = p.player_id
WHERE d.ball >= 15.1 AND d.ball <= 19.6
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END) >= 300
ORDER BY death_wickets DESC
LIMIT 10;

-- Q33: Calculate run rates in Powerplays vs Death Overs by season.
SELECT 
    m.season,
    ROUND((SUM(CASE WHEN d.ball <= 6.0 THEN d.total_runs ELSE 0 END)::DECIMAL / COUNT(DISTINCT d.match_id)) / 2, 2) AS avg_pp_runs_per_innings,
    ROUND((SUM(CASE WHEN d.ball >= 15.1 AND d.ball <= 19.6 THEN d.total_runs ELSE 0 END)::DECIMAL / COUNT(DISTINCT d.match_id)) / 2, 2) AS avg_death_runs_per_innings
FROM fact_deliveries d
JOIN dim_matches m ON d.match_id = m.match_id
GROUP BY m.season
ORDER BY m.season DESC;

-- Q34: Team-wise Powerplay run rates.
SELECT 
    t.team_name,
    ROUND((SUM(CASE WHEN d.ball <= 6.0 THEN d.total_runs ELSE 0 END)::DECIMAL / COUNT(CASE WHEN d.ball <= 6.0 AND d.wides = 0 AND d.noballs = 0 THEN 1 END)) * 6, 2) AS pp_run_rate
FROM fact_deliveries d
JOIN dim_teams t ON d.batting_team_id = t.team_id
GROUP BY t.team_name
ORDER BY pp_run_rate DESC;

-- Q35: Teams that lose the fewest wickets in Powerplays.
SELECT 
    t.team_name,
    ROUND(COUNT(CASE WHEN d.wicket_type IS NOT NULL AND d.ball <= 6.0 THEN 1 END)::DECIMAL / COUNT(DISTINCT d.match_id), 2) AS pp_wickets_lost_per_match
FROM fact_deliveries d
JOIN dim_teams t ON d.batting_team_id = t.team_id
GROUP BY t.team_name
ORDER BY pp_wickets_lost_per_match ASC;

-- ============================================================================
-- TOPIC 8: RUN CHASES & DEFENDING HIGHLIGHTS (Q36 - Q40)
-- ============================================================================

-- Q36: Top 5 Highest Run Chases in IPL History.
WITH InningsScores AS (
    SELECT 
        match_id,
        batting_team_id,
        innings,
        SUM(total_runs) AS innings_total
    FROM fact_deliveries
    GROUP BY match_id, batting_team_id, innings
)
SELECT 
    m.date,
    t1.team_name AS team_defending,
    t2.team_name AS team_chasing,
    i1.innings_total AS target_score,
    i2.innings_total AS runs_chased
FROM dim_matches m
JOIN InningsScores i1 ON m.match_id = i1.match_id AND i1.innings = 1
JOIN InningsScores i2 ON m.match_id = i2.match_id AND i2.innings = 2 AND m.winner_id = i2.batting_team_id
JOIN dim_teams t1 ON i1.batting_team_id = t1.team_id
JOIN dim_teams t2 ON i2.batting_team_id = t2.team_id
ORDER BY target_score DESC
LIMIT 5;

-- Q37: Lowest Scores Successfully Defended.
WITH InningsScores AS (
    SELECT 
        match_id,
        batting_team_id,
        innings,
        SUM(total_runs) AS innings_total
    FROM fact_deliveries
    GROUP BY match_id, batting_team_id, innings
)
SELECT 
    m.date,
    t1.team_name AS defending_team,
    t2.team_name AS chasing_team,
    i1.innings_total AS score_defended,
    i2.innings_total AS chased_score,
    m.winner_runs AS margin
FROM dim_matches m
JOIN InningsScores i1 ON m.match_id = i1.match_id AND i1.innings = 1 AND m.winner_id = i1.batting_team_id
JOIN InningsScores i2 ON m.match_id = i2.match_id AND i2.innings = 2
JOIN dim_teams t1 ON i1.batting_team_id = t1.team_id
JOIN dim_teams t2 ON i2.batting_team_id = t2.team_id
WHERE m.winner_runs > 0 AND m.date IS NOT NULL
ORDER BY score_defended ASC
LIMIT 5;

-- Q38: Win percentage when chasing targets above 180.
WITH InningsScores AS (
    SELECT 
        match_id,
        SUM(CASE WHEN innings = 1 THEN total_runs ELSE 0 END) AS target
    FROM fact_deliveries
    GROUP BY match_id
)
SELECT 
    COUNT(m.match_id) AS total_chases_above_180,
    SUM(CASE WHEN m.winner_runs = 0 AND m.winner_wickets > 0 THEN 1 ELSE 0 END) AS won_chasing,
    ROUND((SUM(CASE WHEN m.winner_runs = 0 AND m.winner_wickets > 0 THEN 1 ELSE 0 END)::DECIMAL / COUNT(m.match_id)) * 100, 2) AS win_rate
FROM dim_matches m
JOIN InningsScores i ON m.match_id = i.match_id
WHERE i.target >= 180;

-- Q39: Team records when chasing vs defending.
SELECT 
    t.team_name,
    COUNT(CASE WHEN m.winner_id = t.team_id AND m.winner_runs > 0 THEN 1 END) AS matches_won_defending,
    COUNT(CASE WHEN m.winner_id = t.team_id AND m.winner_wickets > 0 THEN 1 END) AS matches_won_chasing
FROM dim_teams t
LEFT JOIN dim_matches m ON t.team_id = m.winner_id
GROUP BY t.team_name
ORDER BY matches_won_defending DESC;

-- Q40: Average chasing score at Wankhede Stadium.
SELECT 
    ROUND(AVG(t.score), 2) AS avg_chasing_score_wankhede
FROM dim_venues v
JOIN dim_matches m ON v.venue_id = m.venue_id
JOIN (
    SELECT match_id, SUM(total_runs) AS score 
    FROM fact_deliveries 
    WHERE innings = 2 
    GROUP BY match_id
) t ON m.match_id = t.match_id
WHERE v.venue_name LIKE '%Wankhede%';

-- ============================================================================
-- TOPIC 9: PLAYER & TEAM PROFILE BREAKDOWNS (Q41 - Q45)
-- ============================================================================

-- Q41: Top 10 Player of the Match awards winners.
SELECT 
    p.player_name,
    COUNT(m.match_id) AS potm_count
FROM dim_players p
JOIN dim_matches m ON p.player_id = m.player_of_match_id
GROUP BY p.player_name
ORDER BY potm_count DESC
LIMIT 10;

-- Q42: Team wins split by home and away venues.
SELECT 
    t.team_name,
    COUNT(CASE WHEN m.winner_id = t.team_id THEN 1 END) AS total_wins,
    COUNT(CASE WHEN m.winner_id = t.team_id AND v.city IN ('Mumbai', 'Chennai', 'Kolkata', 'Hyderabad', 'Bangalore', 'Delhi') THEN 1 END) AS city_wins
FROM dim_teams t
JOIN dim_matches m ON t.team_id = m.winner_id
JOIN dim_venues v ON m.venue_id = v.venue_id
GROUP BY t.team_name
ORDER BY total_wins DESC;

-- Q43: Season-wise maximum run scorers (Orange Cap players equivalent).
WITH OrangeCap AS (
    SELECT 
        m.season,
        p.player_name,
        SUM(d.runs_off_bat) AS runs,
        RANK() OVER (PARTITION BY m.season ORDER BY SUM(d.runs_off_bat) DESC) AS rank
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    JOIN dim_players p ON d.striker_id = p.player_id
    GROUP BY m.season, p.player_name
)
SELECT season, player_name, runs
FROM OrangeCap
WHERE rank = 1
ORDER BY season DESC;

-- Q44: Season-wise maximum wicket takers (Purple Cap players equivalent).
WITH PurpleCap AS (
    SELECT 
        m.season,
        p.player_name,
        COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS wickets,
        RANK() OVER (PARTITION BY m.season ORDER BY COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) DESC) AS rank
    FROM fact_deliveries d
    JOIN dim_matches m ON d.match_id = m.match_id
    JOIN dim_players p ON d.bowler_id = p.player_id
    GROUP BY m.season, p.player_name
)
SELECT season, player_name, wickets
FROM PurpleCap
WHERE rank = 1
ORDER BY season DESC;

-- Q45: Century count by player.
SELECT 
    p.player_name,
    COUNT(*) AS centuries
FROM (
    SELECT 
        match_id,
        striker_id,
        SUM(runs_off_bat) AS match_runs
    FROM fact_deliveries
    GROUP BY match_id, striker_id
    HAVING SUM(runs_off_bat) >= 100
) t
JOIN dim_players p ON t.striker_id = p.player_id
GROUP BY p.player_name
ORDER BY centuries DESC
LIMIT 10;

-- ============================================================================
-- TOPIC 10: COMPLEX DATA EXTRAPOLATION (Q46 - Q50)
-- ============================================================================

-- Q46: Bowler profiles: Wickets, Runs Conceded, Average, Economy, Strike Rate.
SELECT 
    p.player_name AS bowler,
    COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END) AS wickets,
    SUM(d.runs_off_bat + d.wides + d.noballs) AS runs_conceded,
    ROUND(SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / NULLIF(COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END), 0), 2) AS bowling_avg,
    ROUND((SUM(d.runs_off_bat + d.wides + d.noballs)::DECIMAL / NULLIF(COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END), 0)) * 6, 2) AS economy,
    ROUND(COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END)::DECIMAL / NULLIF(COUNT(CASE WHEN d.wicket_type IN ('bowled', 'caught', 'caught and bowled', 'lbw', 'stumped', 'hit wicket') THEN 1 END), 0), 2) AS strike_rate
FROM dim_players p
JOIN fact_deliveries d ON p.player_id = d.bowler_id
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wides = 0 AND d.noballs = 0 THEN 1 END) >= 500
ORDER BY wickets DESC
LIMIT 10;

-- Q47: Most expensive overs in IPL History.
SELECT 
    d.match_id,
    m.date,
    t.team_name AS bowling_team,
    p.player_name AS bowler,
    FLOOR(d.ball) AS over_number,
    SUM(d.total_runs) AS runs_in_over
FROM fact_deliveries d
JOIN dim_matches m ON d.match_id = m.match_id
JOIN dim_teams t ON d.bowling_team_id = t.team_id
JOIN dim_players p ON d.bowler_id = p.player_id
GROUP BY d.match_id, m.date, t.team_name, p.player_name, FLOOR(d.ball)
ORDER BY runs_in_over DESC
LIMIT 10;

-- Q48: Team runs scored in last 5 overs (Overs 16-20) across all seasons.
SELECT 
    m.season,
    t.team_name,
    SUM(d.total_runs) AS death_overs_runs
FROM fact_deliveries d
JOIN dim_matches m ON d.match_id = m.match_id
JOIN dim_teams t ON d.batting_team_id = t.team_id
WHERE d.ball >= 15.1 AND d.ball <= 19.6
GROUP BY m.season, t.team_name
ORDER BY m.season DESC, death_overs_runs DESC;

-- Q49: Batsmen with high strike rates (min 200 balls) when chasing in the 2nd Innings.
SELECT 
    p.player_name,
    SUM(d.runs_off_bat) AS runs_scored,
    COUNT(CASE WHEN d.wides = 0 THEN 1 END) AS balls_faced,
    ROUND((SUM(d.runs_off_bat)::DECIMAL / COUNT(CASE WHEN d.wides = 0 THEN 1 END)) * 100, 2) AS strike_rate
FROM fact_deliveries d
JOIN dim_players p ON d.striker_id = p.player_id
WHERE d.innings = 2
GROUP BY p.player_name
HAVING COUNT(CASE WHEN d.wides = 0 THEN 1 END) >= 200
ORDER BY strike_rate DESC
LIMIT 10;

-- Q50: Stadium boundary scoring profile (percentage of stadium runs scored via boundaries).
SELECT 
    v.venue_name,
    SUM(d.total_runs) AS total_runs_scored,
    SUM(CASE WHEN d.runs_off_bat IN (4, 6) THEN d.runs_off_bat ELSE 0 END) AS boundary_runs,
    ROUND((SUM(CASE WHEN d.runs_off_bat IN (4, 6) THEN d.runs_off_bat ELSE 0 END)::DECIMAL / SUM(d.total_runs)) * 100, 2) AS boundary_run_contribution_pct
FROM dim_venues v
JOIN dim_matches m ON v.venue_id = m.venue_id
JOIN fact_deliveries d ON m.match_id = d.match_id
GROUP BY v.venue_name
HAVING SUM(d.total_runs) > 5000
ORDER BY boundary_run_contribution_pct DESC;

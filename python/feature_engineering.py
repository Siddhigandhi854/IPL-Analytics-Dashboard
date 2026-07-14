import pandas as pd
import os
import numpy as np
import logging

# Configure Logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler("python/etl_pipeline.log"),
        logging.StreamHandler()
    ]
)

def build_player_batting_stats(df_del):
    logging.info("Calculating player batting statistics...")
    
    # 1. Total runs scored off bat
    bat_runs = df_del.groupby("striker")["runs_off_bat"].sum().reset_index(name="runs_scored")
    
    # 2. Balls faced: Wides do NOT count as balls faced
    balls_faced = df_del[df_del["wides"] == 0].groupby("striker").size().reset_index(name="balls_faced")
    
    # 3. Dismissals: Wickets where the player dismissed was the striker
    dismissals = df_del[df_del["player_dismissed"] == df_del["striker"]].groupby("striker").size().reset_index(name="dismissals")
    
    # 4. Fours and Sixes
    fours = df_del[df_del["runs_off_bat"] == 4].groupby("striker").size().reset_index(name="fours")
    sixes = df_del[df_del["runs_off_bat"] == 6].groupby("striker").size().reset_index(name="sixes")
    
    # Merge datasets
    bat_df = pd.merge(bat_runs, balls_faced, on="striker", how="outer")
    bat_df = pd.merge(bat_df, dismissals, on="striker", how="left")
    bat_df = pd.merge(bat_df, fours, on="striker", how="left")
    bat_df = pd.merge(bat_df, sixes, on="striker", how="left")
    
    # Fill NaN values with 0
    bat_df = bat_df.fillna(0)
    
    # Cast integers
    bat_df["balls_faced"] = bat_df["balls_faced"].astype(int)
    bat_df["dismissals"] = bat_df["dismissals"].astype(int)
    bat_df["fours"] = bat_df["fours"].astype(int)
    bat_df["sixes"] = bat_df["sixes"].astype(int)
    
    # 5. Advanced Engineered Metrics
    # Strike Rate: (Runs / Balls Faced) * 100
    bat_df["strike_rate"] = np.where(
        bat_df["balls_faced"] > 0,
        round((bat_df["runs_scored"] / bat_df["balls_faced"]) * 100, 2),
        0.0
    )
    
    # Batting Average: Runs / Dismissals
    # If 0 dismissals but scored runs, average is set to runs scored (indicated as undefeated)
    bat_df["batting_average"] = np.where(
        bat_df["dismissals"] > 0,
        round(bat_df["runs_scored"] / bat_df["dismissals"], 2),
        bat_df["runs_scored"].astype(float)
    )
    
    # Boundary Run Percentage: Runs from 4s & 6s as a % of total runs
    boundary_runs = (bat_df["fours"] * 4) + (bat_df["sixes"] * 6)
    bat_df["boundary_run_percentage"] = np.where(
        bat_df["runs_scored"] > 0,
        round((boundary_runs / bat_df["runs_scored"]) * 100, 2),
        0.0
    )
    
    bat_df = bat_df.rename(columns={"striker": "player_name"})
    return bat_df

def build_player_bowling_stats(df_del):
    logging.info("Calculating player bowling statistics...")
    
    # 1. Runs Conceded: Runs off bat + wides + noballs. (Byes and Legbyes do not count against bowler)
    df_del["bowler_runs"] = df_del["runs_off_bat"] + df_del["wides"] + df_del["noballs"]
    bowl_runs = df_del.groupby("bowler")["bowler_runs"].sum().reset_index(name="runs_conceded")
    
    # 2. Legal Balls Bowled: Wides and Noballs are extra balls and do not count as legal balls
    legal_balls = df_del[(df_del["wides"] == 0) & (df_del["noballs"] == 0)].groupby("bowler").size().reset_index(name="balls_bowled")
    
    # 3. Wickets: Bowler's wickets exclude run outs, retired hurt, and obstructing field
    valid_wicket_kinds = {"bowled", "caught", "caught and bowled", "lbw", "stumped", "hit wicket"}
    bowl_wickets = df_del[df_del["wicket_type"].isin(valid_wicket_kinds)].groupby("bowler").size().reset_index(name="wickets")
    
    # 4. Dot Balls: Deliveries where no runs are scored (neither bat nor extra)
    dot_balls = df_del[df_del["total_runs"] == 0].groupby("bowler").size().reset_index(name="dot_balls")
    
    # 5. Total Deliveries Bowled (including extras, to calculate dot ball percentage)
    total_deliveries = df_del.groupby("bowler").size().reset_index(name="total_deliveries")
    
    # Merge datasets
    bowl_df = pd.merge(bowl_runs, legal_balls, on="bowler", how="outer")
    bowl_df = pd.merge(bowl_df, bowl_wickets, on="bowler", how="left")
    bowl_df = pd.merge(bowl_df, dot_balls, on="bowler", how="left")
    bowl_df = pd.merge(bowl_df, total_deliveries, on="bowler", how="left")
    
    # Fill NaN values with 0
    bowl_df = bowl_df.fillna(0)
    
    # Cast integers
    bowl_df["balls_bowled"] = bowl_df["balls_bowled"].astype(int)
    bowl_df["wickets"] = bowl_df["wickets"].astype(int)
    bowl_df["dot_balls"] = bowl_df["dot_balls"].astype(int)
    bowl_df["total_deliveries"] = bowl_df["total_deliveries"].astype(int)
    
    # 6. Advanced Engineered Metrics
    # Economy Rate: (Runs Conceded / Balls Bowled) * 6
    bowl_df["economy_rate"] = np.where(
        bowl_df["balls_bowled"] > 0,
        round((bowl_df["runs_conceded"] / bowl_df["balls_bowled"]) * 6, 2),
        0.0
    )
    
    # Bowling Average: Runs Conceded / Wickets
    bowl_df["bowling_average"] = np.where(
        bowl_df["wickets"] > 0,
        round(bowl_df["runs_conceded"] / bowl_df["wickets"], 2),
        bowl_df["runs_conceded"].astype(float) # Default to total runs if no wickets taken
    )
    
    # Dot Ball Percentage: (Dot Balls / Total Deliveries Bowled) * 100
    bowl_df["dot_ball_percentage"] = np.where(
        bowl_df["total_deliveries"] > 0,
        round((bowl_df["dot_balls"] / bowl_df["total_deliveries"]) * 100, 2),
        0.0
    )
    
    bowl_df = bowl_df.rename(columns={"bowler": "player_name"})
    return bowl_df

def main():
    logging.info("Starting IPL Feature Engineering Pipeline...")
    
    # Load cleaned deliveries
    cleaned_deliveries_path = "dataset/cleaned_deliveries.csv"
    
    if not os.path.exists(cleaned_deliveries_path):
        logging.error(f"Cleaned deliveries file not found at {cleaned_deliveries_path}. Run data_cleaning.py first.")
        return
        
    df_del = pd.read_csv(cleaned_deliveries_path)
    
    # Build Player Stats
    batting_stats = build_player_batting_stats(df_del)
    bowling_stats = build_player_bowling_stats(df_del)
    
    # Save outputs
    batting_stats_path = "dataset/player_batting_stats.csv"
    bowling_stats_path = "dataset/player_bowling_stats.csv"
    
    batting_stats.to_csv(batting_stats_path, index=False)
    bowling_stats.to_csv(bowling_stats_path, index=False)
    
    logging.info(f"Feature engineering outputs saved successfully:")
    logging.info(f" - Batting Stats: {batting_stats_path} ({len(batting_stats)} players)")
    logging.info(f" - Bowling Stats: {bowling_stats_path} ({len(bowling_stats)} players)")

if __name__ == "__main__":
    main()

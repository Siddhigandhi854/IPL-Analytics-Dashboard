import os
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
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

# Visual Aesthetics Configuration
sns.set_theme(style="whitegrid")
plt.rcParams.update({
    'font.size': 11,
    'axes.labelsize': 12,
    'axes.titlesize': 14,
    'xtick.labelsize': 10,
    'ytick.labelsize': 10,
    'figure.titlesize': 16,
    'figure.figsize': (10, 6)
})

# Color Palette Definitions (HSL Inspired sleek colors)
PRIMARY_COLOR = "#1f77b4"  # Royal Slate Blue
SECONDARY_COLOR = "#00a896"  # Premium Teal
HIGHLIGHT_COLOR = "#ff6f59"  # Vivid Salmon
ACCENT_COLOR = "#028090"  # Teal Blue
DARK_COLOR = "#02c39a"

def main():
    logging.info("Starting IPL Exploratory Data Analysis (EDA)...")
    
    # Path Verification
    cleaned_matches_path = "dataset/cleaned_matches.csv"
    cleaned_deliveries_path = "dataset/cleaned_deliveries.csv"
    images_dir = "images"
    
    os.makedirs(images_dir, exist_ok=True)
    
    if not os.path.exists(cleaned_matches_path) or not os.path.exists(cleaned_deliveries_path):
        logging.error("Cleaned datasets missing. Run data_cleaning.py first.")
        return
        
    df_matches = pd.read_csv(cleaned_matches_path)
    df_deliveries = pd.read_csv(cleaned_deliveries_path)
    
    # ------------------ 1. SEASON ANALYSIS ------------------
    logging.info("Plotting Season Runs & Wickets Trend...")
    # Join deliveries with match details to get season
    df_merged = pd.merge(df_deliveries, df_matches[["match_id", "season", "venue"]], on="match_id", how="inner")
    
    season_stats = df_merged.groupby("season").agg(
        total_runs=("total_runs", "sum"),
        total_wickets=("is_wicket", "sum")
    ).reset_index()
    
    fig, ax1 = plt.subplots(figsize=(10, 6))
    
    # Run plot
    color = SECONDARY_COLOR
    ax1.set_xlabel("Season")
    ax1.set_ylabel("Total Runs Scored", color=color)
    sns.barplot(data=season_stats, x="season", y="total_runs", color=color, alpha=0.8, ax=ax1)
    ax1.tick_params(axis='y', labelcolor=color)
    ax1.set_xticklabels(ax1.get_xticklabels(), rotation=45)
    
    # Wicket plot on twin axis
    ax2 = ax1.twinx()
    color = HIGHLIGHT_COLOR
    ax2.set_ylabel("Total Wickets Fallen", color=color)
    sns.lineplot(data=season_stats, x=np.arange(len(season_stats)), y="total_wickets", color=color, marker="o", linewidth=2.5, ax=ax2)
    ax2.tick_params(axis='y', labelcolor=color)
    
    plt.title("IPL Season-by-Season Evolution: Runs & Wickets Trends", pad=20)
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "season_runs_wickets_trend.png"), dpi=300)
    plt.close()
    
    # ------------------ 2. WINNING TEAM ANALYSIS ------------------
    logging.info("Plotting Winning Teams Distribution...")
    win_counts = df_matches[df_matches["winner"] != "Draw/No Result"]["winner"].value_counts().reset_index()
    win_counts.columns = ["team", "wins"]
    
    plt.figure(figsize=(12, 6))
    sns.barplot(data=win_counts, x="wins", y="team", palette="viridis")
    plt.title("Historical IPL Match Win Counts by Franchise", pad=20)
    plt.xlabel("Total Matches Won")
    plt.ylabel("Franchise Name")
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "winning_teams_distribution.png"), dpi=300)
    plt.close()
    
    # ------------------ 3. VENUE ANALYSIS ------------------
    logging.info("Plotting Venue Statistics...")
    # Average runs scored per venue (venues with > 10 matches)
    venue_counts = df_matches["venue"].value_counts()
    top_venues = venue_counts[venue_counts > 10].index
    
    venue_runs = df_merged[df_merged["venue"].isin(top_venues)].groupby(["match_id", "venue"])["total_runs"].sum().reset_index()
    avg_venue_runs = venue_runs.groupby("venue")["total_runs"].mean().reset_index().sort_values(by="total_runs", ascending=False)
    
    plt.figure(figsize=(12, 6))
    sns.barplot(data=avg_venue_runs.head(15), x="total_runs", y="venue", palette="crest")
    plt.title("Top 15 High-Scoring IPL Venues (Avg Match Score)", pad=20)
    plt.xlabel("Average Runs per Match (Both Innings)")
    plt.ylabel("Stadium Venue")
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "venue_toss_win_ratio.png"), dpi=300)
    plt.close()
    
    # ------------------ 4. PLAYER PERFORMANCE (BATSMEN) ------------------
    logging.info("Plotting Top Run Scorers...")
    top_batsmen = df_deliveries.groupby("striker")["runs_off_bat"].sum().reset_index(name="runs").sort_values(by="runs", ascending=False).head(10)
    
    plt.figure(figsize=(10, 6))
    sns.barplot(data=top_batsmen, x="runs", y="striker", palette="flare")
    plt.title("Top 10 Run Scorers in IPL History", pad=20)
    plt.xlabel("Total Runs Scored")
    plt.ylabel("Player Name")
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "top_batsmen.png"), dpi=300)
    plt.close()
    
    # ------------------ 5. PLAYER PERFORMANCE (BOWLERS) ------------------
    logging.info("Plotting Top Wicket Takers...")
    valid_wickets = {"bowled", "caught", "caught and bowled", "lbw", "stumped", "hit wicket"}
    top_bowlers = df_deliveries[df_deliveries["wicket_type"].isin(valid_wickets)].groupby("bowler").size().reset_index(name="wickets").sort_values(by="wickets", ascending=False).head(10)
    
    plt.figure(figsize=(10, 6))
    sns.barplot(data=top_bowlers, x="wickets", y="bowler", palette="mako")
    plt.title("Top 10 Wicket Takers in IPL History", pad=20)
    plt.xlabel("Total Wickets Taken")
    plt.ylabel("Player Name")
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "top_bowlers.png"), dpi=300)
    plt.close()
    
    # ------------------ 6. PHASE ANALYSIS (POWERPLAY VS DEATH) ------------------
    logging.info("Plotting Phase Analysis...")
    # Powerplay: overs 0 to 5 (ball 0.1 to 5.6)
    # Death: overs 15 to 19 (ball 15.1 to 19.6)
    df_merged["phase"] = np.where(df_merged["ball"] <= 6.0, "Powerplay", 
                                  np.where(df_merged["ball"] > 15.0, "Death Overs", "Middle Overs"))
    
    phase_stats = df_merged.groupby(["match_id", "phase"])["total_runs"].sum().reset_index()
    avg_phase_runs = phase_stats.groupby("phase")["total_runs"].mean().reset_index()
    
    plt.figure(figsize=(8, 5))
    sns.barplot(data=avg_phase_runs, x="phase", y="total_runs", order=["Powerplay", "Middle Overs", "Death Overs"], palette="coolwarm")
    plt.title("Average Runs Scored by Match Phase", pad=20)
    plt.xlabel("Match Phase")
    plt.ylabel("Average Runs Scored")
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "powerplay_vs_death_overs.png"), dpi=300)
    plt.close()
    
    # ------------------ 7. BOUNDARY ANALYSIS ------------------
    logging.info("Plotting Boundary Analysis...")
    boundary_counts = df_deliveries[df_deliveries["runs_off_bat"].isin([4, 6])].groupby("runs_off_bat").size().reset_index(name="count")
    boundary_counts["runs_off_bat"] = boundary_counts["runs_off_bat"].map({4: "Fours (4s)", 6: "Sixes (6s)"})
    
    plt.figure(figsize=(6, 5))
    plt.pie(boundary_counts["count"], labels=boundary_counts["runs_off_bat"], autopct='%1.1f%%', colors=[SECONDARY_COLOR, HIGHLIGHT_COLOR], startangle=140)
    plt.title("Historical Split of Boundary Hits", pad=20)
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "boundary_type_analysis.png"), dpi=300)
    plt.close()
    
    # ------------------ 8. CORRELATION HEATMAP ------------------
    logging.info("Plotting Correlation Heatmap...")
    corr_df = df_deliveries[["ball", "runs_off_bat", "extras", "total_runs", "wides", "noballs", "is_wicket"]].corr()
    
    plt.figure(figsize=(8, 6))
    sns.heatmap(corr_df, annot=True, cmap="coolwarm", fmt=".2f", linewidths=.5)
    plt.title("Correlation Matrix of Ball-by-Ball Attributes", pad=20)
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "correlation_heatmap.png"), dpi=300)
    plt.close()
    
    # ------------------ 9. OUTLIER DETECTION (TEAM SCORES) ------------------
    logging.info("Plotting Outlier Detection...")
    innings_scores = df_deliveries.groupby(["match_id", "innings", "batting_team"])["total_runs"].sum().reset_index()
    # Filter teams with significant appearances (exclude defunct ones to see clear outliers)
    active_teams = win_counts["team"].head(8)
    innings_scores_filtered = innings_scores[innings_scores["batting_team"].isin(active_teams)]
    
    plt.figure(figsize=(12, 6))
    sns.boxplot(data=innings_scores_filtered, x="batting_team", y="total_runs", palette="Set2")
    plt.title("Distribution & Outliers of Innings Scores by Franchise", pad=20)
    plt.xlabel("Franchise Team")
    plt.ylabel("Total Runs in an Innings")
    plt.xticks(rotation=30)
    plt.tight_layout()
    plt.savefig(os.path.join(images_dir, "team_innings_runs_outliers.png"), dpi=300)
    plt.close()
    
    logging.info("EDA completed! All plots saved in the 'images' folder.")

if __name__ == "__main__":
    main()

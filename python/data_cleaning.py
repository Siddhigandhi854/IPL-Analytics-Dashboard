import os
import glob
import csv
import pandas as pd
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

# Standardize Team Names
TEAM_NAME_MAPPING = {
    "Delhi Daredevils": "Delhi Capitals",
    "Kings XI Punjab": "Punjab Kings",
    "Rising Pune Supergiants": "Rising Pune Supergiant",
    "Deccan Chargers": "Sunrisers Hyderabad",
    "Gujarat Lions": "Gujarat Lions",
    "Pune Warriors": "Pune Warriors",
    "Kochi Tuskers Kerala": "Kochi Tuskers Kerala"
}

def clean_team_name(name):
    if not name:
        return "Unknown"
    name = name.strip()
    return TEAM_NAME_MAPPING.get(name, name)

def parse_match_file(filepath):
    """
    Parses a single Cricsheet match CSV file.
    Separates metadata (info rows) and ball-by-ball data (ball rows).
    """
    match_id = os.path.basename(filepath).replace(".csv", "")
    info_dict = {
        "match_id": match_id,
        "season": "",
        "date": "",
        "venue": "",
        "city": "",
        "team1": "",
        "team2": "",
        "toss_winner": "",
        "toss_decision": "",
        "winner": "Draw/No Result",
        "winner_runs": 0,
        "winner_wickets": 0,
        "player_of_match": ""
    }
    
    deliveries = []
    teams = []
    dates = []
    players_of_match = []
    
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            reader = csv.reader(f)
            for row in reader:
                if not row:
                    continue
                row_type = row[0].strip()
                
                # Ingest Match Metadata
                if row_type == "info":
                    key = row[1].strip()
                    val = row[2].strip() if len(row) > 2 else ""
                    
                    if key == "season":
                        info_dict["season"] = val
                    elif key == "date":
                        dates.append(val)
                    elif key == "venue":
                        info_dict["venue"] = val
                    elif key == "city":
                        info_dict["city"] = val
                    elif key == "team":
                        teams.append(clean_team_name(val))
                    elif key == "toss_winner":
                        info_dict["toss_winner"] = clean_team_name(val)
                    elif key == "toss_decision":
                        info_dict["toss_decision"] = val
                    elif key == "winner":
                        info_dict["winner"] = clean_team_name(val)
                    elif key == "winner_runs":
                        info_dict["winner_runs"] = int(val) if val.isdigit() else 0
                    elif key == "winner_wickets":
                        info_dict["winner_wickets"] = int(val) if val.isdigit() else 0
                    elif key == "player_of_match":
                        players_of_match.append(val)
                
                # Ingest Ball-by-ball deliveries
                elif row_type == "ball":
                    # Fill structure safely even if columns are missing
                    padded_row = row + [""] * (21 - len(row))
                    
                    delivery = {
                        "match_id": match_id,
                        "innings": int(padded_row[1]),
                        "ball": float(padded_row[2]),
                        "batting_team": clean_team_name(padded_row[3]),
                        "striker": padded_row[4].strip(),
                        "non_striker": padded_row[5].strip(),
                        "bowler": padded_row[6].strip(),
                        "runs_off_bat": int(padded_row[7]) if padded_row[7].isdigit() else 0,
                        "extras": int(padded_row[8]) if padded_row[8].isdigit() else 0,
                        "wides": int(padded_row[9]) if padded_row[9].isdigit() else 0,
                        "noballs": int(padded_row[10]) if padded_row[10].isdigit() else 0,
                        "byes": int(padded_row[11]) if padded_row[11].isdigit() else 0,
                        "legbyes": int(padded_row[12]) if padded_row[12].isdigit() else 0,
                        "penalty": int(padded_row[13]) if padded_row[13].isdigit() else 0,
                        "wicket_type": padded_row[14].strip() if padded_row[14] else None,
                        "player_dismissed": padded_row[15].strip() if padded_row[15] else None,
                        "fielder": padded_row[18].strip() if padded_row[18] else None
                    }
                    deliveries.append(delivery)
                    
        # Post-process info list items
        if len(teams) >= 2:
            info_dict["team1"] = teams[0]
            info_dict["team2"] = teams[1]
        elif len(teams) == 1:
            info_dict["team1"] = teams[0]
            info_dict["team2"] = "Unknown"
            
        if dates:
            info_dict["date"] = dates[0] # Take first date of play
            
        if players_of_match:
            info_dict["player_of_match"] = players_of_match[0]
            
        return info_dict, deliveries
        
    except Exception as e:
        logging.error(f"Error parsing file {filepath}: {str(e)}")
        return None, []

def main():
    logging.info("Starting IPL Data ETL Ingestion Pipeline...")
    
    # Path Configuration
    raw_data_dir = "dataset"
    cleaned_matches_path = "dataset/cleaned_matches.csv"
    cleaned_deliveries_path = "dataset/cleaned_deliveries.csv"
    
    # Find all match files (numerical name CSVs)
    csv_files = [f for f in glob.glob(os.path.join(raw_data_dir, "*.csv")) 
                 if os.path.basename(f).replace(".csv", "").isdigit()]
    
    logging.info(f"Discovered {len(csv_files)} matches in {raw_data_dir}")
    
    all_matches = []
    all_deliveries = []
    
    for filepath in csv_files:
        match_info, match_deliveries = parse_match_file(filepath)
        if match_info:
            all_matches.append(match_info)
            all_deliveries.extend(match_deliveries)
            
    if not all_matches:
        logging.warning("No matches parsed successfully. Pipeline terminating.")
        return
        
    # Convert lists to DataFrames
    df_matches = pd.DataFrame(all_matches)
    df_deliveries = pd.DataFrame(all_deliveries)
    
    # ------------------ DATA CLEANING & VALIDATION ------------------
    logging.info("Starting Data Cleaning & Normalization...")
    
    # 1. Missing Value Imputation
    df_matches["city"] = df_matches["city"].replace("", "Unknown").fillna("Unknown")
    df_matches["venue"] = df_matches["venue"].fillna("Unknown")
    
    # 2. Duplicate Removal
    duplicate_deliveries_count = df_deliveries.duplicated(subset=["match_id", "innings", "ball"]).sum()
    if duplicate_deliveries_count > 0:
        logging.info(f"Removing {duplicate_deliveries_count} duplicate deliveries...")
        df_deliveries = df_deliveries.drop_duplicates(subset=["match_id", "innings", "ball"])
        
    # 3. Datatype Conversions
    df_matches["date"] = pd.to_datetime(df_matches["date"], errors="coerce")
    df_matches["winner_runs"] = df_matches["winner_runs"].astype(int)
    df_matches["winner_wickets"] = df_matches["winner_wickets"].astype(int)
    
    df_deliveries["innings"] = df_deliveries["innings"].astype(int)
    df_deliveries["ball"] = df_deliveries["ball"].astype(float)
    df_deliveries["runs_off_bat"] = df_deliveries["runs_off_bat"].astype(int)
    df_deliveries["extras"] = df_deliveries["extras"].astype(int)
    df_deliveries["wides"] = df_deliveries["wides"].astype(int)
    df_deliveries["noballs"] = df_deliveries["noballs"].astype(int)
    df_deliveries["byes"] = df_deliveries["byes"].astype(int)
    df_deliveries["legbyes"] = df_deliveries["legbyes"].astype(int)
    df_deliveries["penalty"] = df_deliveries["penalty"].astype(int)
    
    # Add calculated columns for downstream ease
    df_deliveries["total_runs"] = df_deliveries["runs_off_bat"] + df_deliveries["extras"]
    df_deliveries["is_wicket"] = df_deliveries["player_dismissed"].notna().astype(int)
    
    # Validate Output
    logging.info(f"Total Matches Ingested: {len(df_matches)}")
    logging.info(f"Total Deliveries Ingested: {len(df_deliveries)}")
    
    # Save Cleaned Datasets
    df_matches.to_csv(cleaned_matches_path, index=False)
    df_deliveries.to_csv(cleaned_deliveries_path, index=False)
    
    logging.info(f"Cleaned datasets saved successfully:")
    logging.info(f" - Matches: {cleaned_matches_path}")
    logging.info(f" - Deliveries: {cleaned_deliveries_path}")

if __name__ == "__main__":
    main()

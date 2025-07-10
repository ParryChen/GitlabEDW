"""
Runs the main flow to extract data from Handbook
and then uploads to Snowflake
"""
# extract/codeowners/codeowners_extract.py
from extract.utils import snowflake_stage_load_copy_remove
from codeowners_parser import (fetch_codeowners_content, parse_codeowners_content)

def extract_codeowners():
    """Main extraction function"""
    
    # Fetch the CODEOWNERS file
    repo_url = "https://gitlab.com/gitlab-com/content-sites/handbook/-/raw/main/.gitlab/CODEOWNERS"
    content = fetch_codeowners_content(repo_url)
    
    # Parse the content
    parsed_data = parse_codeowners_content(content)
    
    # Load to Snowflake using existing utility
    snowflake_stage_load_copy_remove(
        parsed_data,
        "raw.handbook.codeowners_data",  
        "codeowners_temp_stage",
        snowflake_engine,
        type="CSV"
    )
    
    print(f"Successfully loaded {len(parsed_data)} CODEOWNERS records to RAW.HANDBOOK")

if __name__ == "__main__":
    extract_codeowners()
    info("Complete.")
"""
Runs the main flow to extract data from Handbook
and then uploads to Snowflake
"""

import json
import requests
from datetime import datetime
from logging import info
from os import environ
from typing import Dict, List

"""
from gitlabdata.orchestration_utils import (
    snowflake_engine_factory,
    snowflake_stage_load_copy_remove,
) 
"""

def get_codeowners_content(handbook_type, private_token=None):
    """
    Get CODEOWNERS content from GitLab API
    
    Args:
        handbook_type (str): 'public' or 'internal'
        private_token (str, optional): Required for internal handbook access
        
    Returns:
        str: Raw CODEOWNERS file content
        
    Raises:
        ValueError: If handbook_type is not valid
        requests.HTTPError: If API request fails
    """
    
    # Define URLs for each handbook
    urls = {
        'public': 'https://gitlab.com/api/v4/projects/gitlab-com%2Fcontent-sites%2Fhandbook/repository/files/.gitlab%2FCODEOWNERS/raw?ref=main',
        'internal': 'https://gitlab.com/api/v4/projects/gitlab-com%2Fcontent-sites%2Finternal-handbook/repository/files/.gitlab%2FCODEOWNERS/raw?ref=main'
    }
    
    if handbook_type not in urls:
        raise ValueError("handbook_type must be 'public' or 'internal'")
    
    url = urls[handbook_type]
    
    # Set headers if token is provided
    headers = {"PRIVATE-TOKEN": private_token} if private_token else {}
    
    # Make request
    response = requests.get(url, headers=headers)
    response.raise_for_status()
    
    return response.text


def _extract_codeowner_parser(content: str) -> List[Dict]:
    """Parse CODEOWNERS file content into structured data"""
    extraction_time = datetime.now() # Ensures all records from the same extraction run have identical timestamp
    rules = []
    current_group = None
    
    for line_num, line in enumerate(content.split('\n'), 1):
        line = line.strip()
        
        # Skip empty lines and comments
        if not line or line.startswith('#'):
            continue
        
        # Check if line is a group definition
        if line.startswith('^[') and line.endswith(']'):
            current_group = line[2:-1]  # Extract group name
            continue
        
        # Parse ownership line
        parts = line.split()
        if len(parts) < 2:
            continue
            
        file_path = parts[0]
        owners = parts[1:]
        
        # Create a record for each owner
        for owner in owners:
            rules.append({
                'line_number': line_num,
                'group_name': current_group,
                'handbook_path': file_path,
                'owner': owner.lstrip('@'),
                'owner_type': 'team' if '/' in owner else 'user',
                'original_row': line,
                'extracted_at': extraction_time.isoformat()

            })
    
    return rules

def extract_public_hb_codeowner() -> List[Dict]:
    """Extract CODEOWNERS data from public handbook"""
    content = get_codeowners_content('public')
    return _extract_codeowner_parser(content)


def extract_internal_hb_codeowner() -> List[Dict]:
    """Extract CODEOWNERS data from internal handbook"""
    config_dict = environ.copy()
    private_token = config_dict.get('GITLAB_PRIVATE_TOKEN')
    content = get_codeowners_content('internal', private_token)
    return _extract_codeowner_parser(content)


if __name__ == "__main__":
    public_json = extract_public_hb_codeowner()
    info("Complete.")
    """
    # For testing - extract public handbook data
    public_json = extract_public_hb_codeowner()
    print(json.dumps(public_json, indent=2))
    info("Complete.")
    """

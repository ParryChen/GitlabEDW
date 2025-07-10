# extract/codeowners/codeowners_parser.py
import requests
from datetime import datetime
from typing import List, Dict

def fetch_codeowners_content(repo_url: str) -> str:
    """Fetch CODEOWNERS file from GitLab repository"""
    # For public handbook repo: https://gitlab.com/gitlab-com/content-sites/handbook/-/raw/main/.gitlab/CODEOWNERS
    # For internal handbook repo: https://gitlab.com/gitlab-com/content-sites/internal-handbook/-/blob/main/.gitlab/CODEOWNERS
    response = requests.get(repo_url)
    response.raise_for_status()
    return response.text

def parse_codeowners_content(content: str) -> List[Dict]:
    """Parse CODEOWNERS file content into structured data"""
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
                'owner_type': 'team' if owner.startswith('@') and '/' in owner else 'user',
                'original_row': line,
                'extracted_at': datetime.now()
            })
    
    return rules
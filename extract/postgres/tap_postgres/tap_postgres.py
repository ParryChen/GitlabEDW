import yaml
from typing import Dict, List

from fire import Fire

def manifest_reader(file_path: str) -> Dict[str, str]:
    """
    Read a manifest file into a dictionary and pass it back.
    """

    with open(file_path, 'r') as file:
        manifest_dict = yaml.load(file)

    print(manifest_dict)

if  __name__ == "__main__":
    manifest_reader('manifests/ci_stats_db_manifest.yaml')

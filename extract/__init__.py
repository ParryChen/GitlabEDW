"""
Tweak test_path as due to script execution way in Airflow,
can't touch the original code
"""

import os
import sys

TEST_PATH = [
    "extract/adaptive/src",
    "extract/data_classification",
    "extract/gitlab_deduplication",
    "extract/gitlab_data_yaml",
    "extract/hackerone/src",
    "extract/kantata/src",
    "extract/level_up_thought_industries/src",
    "extract/saas_usage_ping",
]



def create_test_path(folder_list: list) -> None:
    """
    Append test directories to the system path to enable test discovery and execution.

    This function takes a list of relative paths to test directories and adds their
    absolute paths to sys.path. This allows tests to import modules from different
    directories in the project structure.
    """
    absolute_test_path = os.path.dirname(os.path.realpath(__file__))
    base_path = absolute_test_path[: absolute_test_path.find("extract")]

    for relative_path in folder_list:
        test_dir = os.path.join(base_path, relative_path)
        if test_dir not in sys.path:
            sys.path.append(test_dir)


if __name__ == "__main__":
    create_test_path(folder_list=TEST_PATH)

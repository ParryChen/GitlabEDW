#!/bin/bash

# Usage: ./find-mr.sh <orphaned_commit_hash>
# Finds the MR-linked version of a commit

orphaned_commit="$1"

if [ -z "$orphaned_commit" ]; then
    echo "Usage: $0 <commit_hash>"
    exit 1
fi

# Get commit details
author=$(git log -1 --format="%an" "$orphaned_commit" 2>/dev/null)
date=$(git log -1 --format="%ad" --date=iso "$orphaned_commit" 2>/dev/null)
subject=$(git log -1 --format="%s" "$orphaned_commit" 2>/dev/null)

if [ -z "$author" ]; then
    echo "Commit not found: $orphaned_commit"
    exit 1
fi

echo "Looking for MR-linked version of:"
echo "  Author: $author"
echo "  Date: $date" 
echo "  Message: $subject"
echo ""

# Find all commits with same author, date, and subject
echo "Found duplicates:"
git log --all --format="%H|%an|%ad|%s" --date=iso | \
while IFS='|' read hash commit_author commit_date message; do
    # Check if author, date, and message match exactly
    if [ "$commit_author" = "$author" ] && [ "$commit_date" = "$date" ] && [ "$message" = "$subject" ]; then
        # Check if reachable
        if git merge-base --is-ancestor "$hash" HEAD 2>/dev/null; then
            reachable="✓ reachable"
        else
            reachable="✗ orphaned"
        fi
        
        echo "${hash:0:8} - $reachable"
        echo -e "  GitLab: \033]8;;https://gitlab.com/gitlab-data/analytics/-/commit/$hash\033\\https://gitlab.com/gitlab-data/analytics/-/commit/$hash\033]8;;\033\\"
    fi
done
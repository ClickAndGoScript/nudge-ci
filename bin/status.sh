#!/usr/bin/env bash
# Sets the "macOS" commit status on the private repository. Needs GH_TOKEN, SOURCE_REPO, SHA.
#   status.sh <pending|success|failure|error> <description>
set -euo pipefail
gh api -X POST "repos/$GITHUB_REPOSITORY_OWNER/$SOURCE_REPO/statuses/$SHA" \
    -f state="$1" -f description="$2" -f context=macOS \
    -f target_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID" \
    >/dev/null 2>&1 || { echo "could not set the status (is STATUS_TOKEN set and not expired?)"; exit 1; }

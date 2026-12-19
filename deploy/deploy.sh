#!/usr/bin/env bash
# Manually redeploy the Portfolio API (normally every push to main does this).
# Runs the same GitHub Actions workflow and follows it until it finishes.
# Needs the GitHub CLI (`gh auth login`). See deploy/README.md.
set -euo pipefail
cd "$(dirname "$0")/.."

REF="${1:-main}"
gh workflow run deploy.yml --ref "$REF"
sleep 5
RUN_ID=$(gh run list --workflow deploy.yml --limit 1 --json databaseId -q '.[0].databaseId')
gh run watch "$RUN_ID" --exit-status

#!/usr/bin/env bash
# Prints the body of the latest comment the pipeline App posted that starts
# with <marker>, or nothing.
#
#   tool/ai/pipeline-note.sh <issue.json> <marker>
#
# <issue.json> comes from trusted-issue.sh.
set -euo pipefail
jq -r --arg m "$2" \
  '[.comments[] | select(.pipeline and (.body | startswith($m)))] | last | .body // ""' \
  "$1"

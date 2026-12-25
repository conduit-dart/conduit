#!/usr/bin/env bash
# Writes the issue the AI pipeline works on, with untrusted comments removed.
#
#   tool/ai/trusted-issue.sh <out.json>
#
# Env: GH_TOKEN, REPO (owner/name), ISSUE (number), AI_APP_ID (the
# pipeline's GitHub App id).
#
# The output has the shape of `gh issue view --json
# number,title,body,labels,comments`, but `comments` only holds what
# trusted_comments.jq keeps: the pipeline App's own comments and those by
# owners, members and collaborators. Each comment carries `.pipeline`, true
# only for the App's comments; select pipeline notes (research, dependency
# candidates, split proposals) with `.pipeline`, never by marker alone.
set -euo pipefail

out=$1
: "${REPO:?}" "${ISSUE:?}" "${AI_APP_ID:?}"
here=$(cd "$(dirname "$0")" && pwd)

comments=$(gh api --paginate "repos/${REPO}/issues/${ISSUE}/comments" --jq '.[]' \
  | jq -s --arg app "$AI_APP_ID" -f "$here/trusted_comments.jq")

gh api "repos/${REPO}/issues/${ISSUE}" \
  | jq --argjson comments "$comments" '{
      number: .number,
      title: .title,
      body: (.body // ""),
      labels: [.labels[] | {name: .name}],
      comments: $comments
    }' > "$out"

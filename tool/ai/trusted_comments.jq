# Filters a REST issue-comments array (GET /repos/{o}/{r}/issues/{n}/comments,
# all pages slurped and flattened) down to the comments the AI pipeline may
# act on or show to an agent:
#
#   * comments the pipeline's own GitHub App posted (`pipeline: true`), and
#   * comments by repository owners, members and collaborators.
#
# Anyone can open an account and comment on a public issue, so comments from
# anyone else are dropped. A comment that merely *starts with* a pipeline
# marker such as `<!-- conduit-ai:research -->` is not trusted on its own;
# callers must also check `.pipeline`.
#
# Args: --arg app <GitHub App id>
# Output shape matches `gh issue view --json comments` (.author.login,
# .authorAssociation, .body) plus `.pipeline`.
[ .[]
  | {
      author: { login: .user.login },
      authorAssociation: .author_association,
      body: (.body // ""),
      createdAt: .created_at,
      pipeline: (
        .user.type == "Bot"
        and ((.performed_via_github_app.id // -1) | tostring) == $app
      )
    }
  | select(
      .pipeline
      or (.authorAssociation | IN("OWNER", "MEMBER", "COLLABORATOR"))
    )
]

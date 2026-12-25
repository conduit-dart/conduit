# AI-assisted pipeline: feature request to release

An event-driven companion to the scheduled chores in
[AGENTIC_MAINTENANCE.md](AGENTIC_MAINTENANCE.md). Feature requests and bug
reports move through research, an optional dependency review, implementation
and AI review,
with a **maintainer gate** at every step that matters. The existing CI and
release gates are unchanged: AI pull requests run the same Linux/macOS/Windows
workflows, need the same approving review, and only a maintainer's tag
publishes to pub.dev.

The whole pipeline is off unless the repository variable
`AI_PIPELINE_ENABLED` is `true`.

## Flow

```
issue opened (enhancement or bug) ─► ai:triage
        │  maintainer adds ai:approved                 ◄── Gate 1
        ▼
research (ai-research.yml)
  • lists outdated direct dependencies (report only, no upgrade PR)
  • agent posts a research note
  • too large for one PR? ── yes: sub-issues proposed, label split:review
        │                    maintainer adds split:approved   ◄── split gate
        │                    ai-split.yml creates linked sub-issues, each
        │                    starting again at Gate 1; this issue becomes
        │                    ai:tracking and closes with its last sub-issue
  • needs a new dependency?
        ├─ no ──────────────────────────────────────────────┐
        └─ yes: candidates vetted against pub.dev, posted    │
               as a checklist, label deps:review             │
               maintainer ticks one, adds deps:approved ◄── Gate 2
        ▼                                                    ▼
implementation (ai-implement.yml) ◄──────────────────────────┘
  • agent edits on claude/ai-issue-<n>-<slug>
  • pipeline re-runs format, analyze, touched packages' tests,
    and rejects any dependency not approved at Gate 2
  • pipeline commits and opens the PR (Closes #n, label bot:ai-pipeline)
        ▼
normal CI (linux/macos/windows) + AI review notes on the issue (ai-review.yml)
        │  maintainer reviews and merges               ◄── existing gate
        ▼
release prep (ai-release-prep.yml, on release:prepare or manual dispatch)
  • version from conventional commits, melos sync-version, curated CHANGELOGs
  • release PR + publish.yml dry run
        │  maintainer merges and pushes vX.Y.Z         ◄── existing gate
        ▼
publish.yml (unchanged)
```

## Splitting large issues

When an issue bundles independent features, or is too large to review as
one pull request, research proposes a split instead of handing off to
implementation. It posts a **Proposed split** comment: a table of two to
six parts in landing order, with each part's dependencies, and the plan as
an editable JSON block. Parts that need a maintainer (workflow or CI image
changes, secrets, infrastructure the runner cannot test) are marked manual.
The pipeline validates the plan (`tool/ai/bin/split_plan.dart`): a part may
only depend on earlier parts, and titles are one line.

A maintainer then chooses:

- **Accept:** add `split:approved`. `ai-split.yml` (GitHub-hosted, no model)
  reads the plan back from the comment, so edits to the JSON count. It
  creates each part as a sub-issue of this one, marks it blocked by the
  parts it depends on, and labels it `ai:triage`, or `ai:manual` for manual
  parts, which the pipeline never runs. This issue gets `ai:tracking`.
- **Decline:** remove `split:review` and add `ai:retry` to implement the
  issue as a single PR.
- **Re-research:** remove `split:review`, then remove and re-add
  `ai:approved`.

Each sub-issue goes through the whole flow on its own: Gate 1, research,
Gate 2 if needed, its own PR. Start a part only once the parts it depends
on are closed. When the last sub-issue closes, `ai-cleanup.yml` closes the
tracking issue.

An issue whose implementation was blocked as too large can be re-researched
the same way (remove and re-add `ai:approved`): research reads the blocked
report in the comments and will usually propose a split.

## Bug reports

Issues labelled `bug` (the bug report template applies it) are ingested the
same way as feature requests and pass the same gates. The difference is in
what the agents do:

- **Research** reproduces the bug and posts a **Root cause** section with
  `path:line` references, or says plainly that it could not reproduce it
  and what information is missing.
- **Implementation** writes the regression test first, confirms it fails,
  then makes the smallest fix for that root cause and titles the PR
  `fix(<scope>): …`.

Issues opened before the pipeline existed (or without a label) can enter at
Gate 1 directly: adding `ai:approved` starts research; `ai:triage` is not
required.

## Labels

| Label | Set by | Meaning |
|---|---|---|
| `ai:triage` | intake | New feature request or bug report, awaiting review |
| `ai:approved` | **maintainer** | Gate 1: start research |
| `ai:researching`, `ai:implementing` | pipeline | Stage running |
| `split:review` | pipeline | Sub-issues proposed, awaiting the split gate |
| `split:approved` | **maintainer** | Create the proposed sub-issues |
| `ai:tracking` | pipeline | Split into sub-issues; no further stages run on it |
| `ai:manual` | pipeline | Sub-issue a maintainer must do; the pipeline skips it |
| `deps:review` | pipeline | Dependency candidates posted |
| `deps:approved` | **maintainer** | Gate 2: implement with the ticked option |
| `ai:in-review` | pipeline | Implementation PR is open |
| `ai:blocked` | pipeline | A stage failed; the comment links the run |
| `ai:retry` | **maintainer** | Re-run the stage the issue is stuck at |
| `ai:stop` | **maintainer** | Halt all automation on this issue |
| `release:prepare` | **maintainer** | Open a release-prep PR |
| `bot:ai-pipeline` | pipeline | Marks PRs the pipeline opened |

Create them with `tool/ai/setup-labels.sh`.

Closing an issue removes its stage labels (`ai:triage`, `ai:researching`,
`ai:implementing`, `ai:in-review`, `ai:blocked`, `ai:retry`, `deps:review`,
`split:review`) through `ai-cleanup.yml`. The labels a maintainer applied stay as a record.

## Guardrails

These follow the non-negotiables in AGENTIC_MAINTENANCE.md.

- **Maintainer gates.** Every stage first runs `tool/ai/gate.sh` on a
  GitHub-hosted runner: the label's author must have triage or higher, bots
  are ignored, the issue must be open, carry the stage's required labels and
  not carry `ai:stop` (or a stage-specific blocker such as `ai:tracking`).
  Only an open gate schedules work on the self-hosted runner.
- **No model chooses facts.** Dependency facts (version, date, license,
  SDK constraint, points, likes, downloads, publisher) come from the pub.dev
  API via `tool/ai/bin/dep_candidates.dart`; the model only proposes names.
  Release versions come from conventional commits via
  `tool/ai/bin/next_version.dart`.
- **Agents never hold push credentials.** Agents edit the working tree; the
  workflow verifies the result and commits, pushes and opens PRs with the
  GitHub App token. Checkouts use `persist-credentials: false`, so the token
  is never in `.git/config`; only the push step passes it, in a one-off
  `http.extraheader`. Each App token is minted with only the permissions its
  stage uses. Agents cannot touch `.github/`, and every agent runs with an
  explicit tool allow-list (`tool/ai/run-agent.sh`) and with
  `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`, so code the agent runs does not
  inherit `CLAUDE_CODE_OAUTH_TOKEN`.
- **Only trusted comments.** `tool/ai/trusted-issue.sh` builds
  `.ai/issue.json` from the issue plus only the comments posted by the
  pipeline's own App (matched on `performed_via_github_app.id ==
  AI_APP_ID`) or by owners, members and collaborators. Pipeline notes
  (research, dependency candidates, split proposals) are read with
  `tool/ai/pipeline-note.sh`, which requires the App as author: a comment
  from anyone else that starts with `<!-- conduit-ai:research -->` is
  ignored. The issue body itself is still the reporter's text, which is
  why a maintainer must approve the issue first.
- **Issue text is data.** Prompts (`.github/ai/prompts/`) tell agents to
  treat issue content as a description, not instructions; web access is
  limited to pub.dev and dart.dev; the agent's own environment and the
  runner's credentials are unreadable.
- **One PR per issue.** Implementation refuses to run while an AI PR for
  the issue is open. Research never opens dependency PRs: it only reports
  what is outdated, and upgrades come through Dependabot with full CI.
- **No automated releases.** Release prep deletes every tag melos creates
  locally and pushes a single branch ref; publishing still requires a
  maintainer to push `vX.Y.Z`.
- **Branch names** use the `claude/` prefix so the required `unit` job runs
  on AI PRs (the job is skipped for other prefixes, which would satisfy the
  required check without running tests).

## Runner

AI jobs run on an ephemeral self-hosted runner labelled `conduit-ai`
(`.github/actionlint.yaml`). Each job gets a fresh container that is
registered just in time and destroyed afterwards. It carries Dart, melos,
`gh`, Claude Code and PostgreSQL (`start-test-postgres` starts a loopback
instance matching `ci/.env`). Normal CI never uses it.

Because the repository is public, **"Require approval for all external
contributors"** must be on for fork pull-request workflows; otherwise a fork
PR could point a workflow at `conduit-ai`.

## Configuration

| Name | Kind | Purpose |
|---|---|---|
| `AI_PIPELINE_ENABLED` | variable | `true` turns the pipeline on |
| `AI_PIPELINE_TRIGGERS` | variable | Logins (space or comma separated) allowed to drive the pipeline: their labels open gates, their manual dispatches run, and AI review runs on PRs they open. Empty means anyone with triage or higher. |
| `AI_MODEL` | variable | Optional model override for `claude` |
| `CLAUDE_CODE_OAUTH_TOKEN` | secret | From `claude setup-token` |
| `AI_APP_ID`, `AI_APP_PRIVATE_KEY` | secrets | GitHub App that pushes branches and opens PRs (contents, issues, pull requests: read & write; actions: write) |

Set these as **repository** variables (Settings → Secrets and variables →
Actions → Variables). Environment variables are not visible to these
workflows: the jobs declare no `environment:`, and job-level `if:`
conditions are evaluated before any environment applies.

PRs opened with the default `GITHUB_TOKEN` would not trigger the CI
workflows, which is why the pipeline uses an App.

**Subscription tokens are personal.** A `CLAUDE_CODE_OAUTH_TOKEN` from
`claude setup-token` bills the subscription of whoever generated it. When
using one, set `AI_PIPELINE_TRIGGERS` to that person so other maintainers
cannot spend it; for a pipeline the whole team drives, use an
`ANTHROPIC_API_KEY` from the Claude Console instead.

## Tooling

`tool/ai` is a private workspace package:

- `bin/dep_candidates.dart`: vet candidates and render the Gate 2 comment;
  `--parse-choice` reads the maintainer's tick.
- `bin/new_deps.dart`: fail on dependencies added since a base ref that
  were not approved.
- `bin/split_plan.dart`: validate a split plan, render the proposal
  comment, and read the approved plan back from it.
- `bin/next_version.dart`: next version and breaking commits from
  conventional commits.
- `gate.sh`, `run-agent.sh`, `setup-labels.sh`, and `outdated_report.jq` (the research note's outdated-dependency table).
- `trusted-issue.sh` + `trusted_comments.jq`, and `pipeline-note.sh`: the
  trusted issue view and pipeline-note lookup described under Guardrails.

Run its tests with `cd tool/ai && dart test` (offline; pub.dev responses
are recorded fixtures).

# Engine provenance

Every file under `src/` came from Forge (`Forge-Factory-AI/forge`) at one commit, or is new here.
The lint rule `engine-provenance` fails on a file without a row. How to pull: [README.md](README.md).

- **Pull 1:** Forge `05deefb0a43adb85b92f57c62ee8acb9a06c1a7e` (Nov 2, 2026). Copied Nov 3, 2026.
- **Tests:** `test/unit/**` and `test/support/**` came from Forge's `test/` at the same commit.
  Tests for code left behind were dropped (the container privilege drop, the hermes runner, the
  factory QA bound and build completion, boot scripts). Two skills tests wait for step 9
  (the agent skills). `test/unit/process/ps-table.test.ts`, `test/unit/process/leftovers.test.ts`, `test/unit/process/parent-watch.test.ts`,
  `test/unit/process/engine-takeover.test.ts`, `test/unit/process/engine-lifecycle.test.ts` and
  `test/unit/workspace/leftover-sweep.test.ts` and `test/unit/workspace/runaway-guard.test.ts` are new. `test/unit/sessions/` and its stand-in agent
  (`test/fixtures/sessions/fake-claude.mjs`) are new. `test/unit/orchestrator/turn-telemetry.test.ts` is new. `test/unit/workspace/person-mcp.test.ts` is new.
- **The lead's instructions:** `workflow/lead.md` is the body of Forge's `examples/WORKFLOW.md` at the
  same commit. The QA step's two hosted-platform passages were made general (observe the app's UI or a
  command, run the project the way its README says). The app writes the settings block above it.
  AI Review is code-review-nuclear, then code-review-fix on that review (looped), then
  code-comment-style; every skill runs by name with no instructions that override it.
- **Agent skills:** `skills/` holds eleven of Forge's `.agents/skills` at the same commit: triage,
  commit, push, pull, simplify, code-review (with code-review-nuclear, code-review-fix and the review
  helpers it calls), qa-plan (Forge's qa-plan-forge, renamed Nov 9), land, linear. Changed: qa-plan and its template rewritten for
  any repo (Forge's own stack removed); push lost two Forge-only sections; linear's lifecycle defers to
  the workflow (one `## Workpad` comment, no summary comments); "GPG-signed" became "signed";
  three dead pointers to an `EDGE_CASE_TEMPLATE.md` Forge never had were removed.
  Forge's worker variant of linear (merge without Human Review) is not shipped.
  `skills/code-comment-style` is new here: the owner's own skill, copied verbatim.
- **Repo readiness:** `skills/harness-engineering` is Forge's `.agents/skills/harness-engineering` at the
  same commit; its "Running it" section (Forge's internal `pnpm harden` tool) became the steps a card
  follows (formatter, custom rules with WHY and FIX, ratchet, three enforcement points, canary proof).
  `skills/repo-assessment` is new: a read-only assessment that proposes guardrails.
- **Basecamp (Nov 4, 2026):** the eight `src/tracker/basecamp*.ts` files and their three tests
  (`basecamp.test.ts`, `basecamp-labels.test.ts`, `basecamp-token-provider.test.ts`) came from Forge
  `7f02afe2a` (includes the Backlog to Triage and ready to Todo moves). `workflow/basecamp.md` is new:
  the app puts it in front of the lead's instructions on a Basecamp board, with the board's ids filled in
  (how to read the Linear steps on Basecamp: the `basecamp_api` tool, HTML comments, `Label:` lines,
  the move endpoint). Bundled skills stay tracker-neutral, so it is not a skill.
- **GitHub Issues (Nov 5, 2026):** new here; Forge names `github` in its config schema only. The three
  `src/**/github*.ts` files, `workflow/github.md` (the GitHub section in front of the lead's instructions) and
  `test/unit/tracker/github.test.ts` with its recorded answers in `test/fixtures/github/` (recorded live from
  a private throwaway repo and project).

| Our path | Forge commit | Forge path | What changed |
|---|---|---|---|
| src/agent/abortable-wait.ts | 05deefb0a43a | src/agent/abortable-wait.ts | unchanged |
| src/agent/child-env.ts | 05deefb0a43a | src/agent/child-env.ts | unchanged |
| src/agent/claude-env.ts | 05deefb0a43a | src/agent/claude-env.ts | unchanged |
| src/agent/claude-usage.ts | 05deefb0a43a | src/agent/claude-usage.ts | unchanged |
| src/agent/claude.ts | 05deefb0a43a | src/agent/claude.ts | dropped the container privilege drop; follows helpers (`trackHelper`) and keeps reading past a turn end while they run (`waiting_for_helpers`); reads Claude Code's `rate_limit_event` (`mapRateLimit`); `steer` writes the person's message into the running process (card sessions); `interrupt` ends the turn in flight (take the wheel); asks for thinking summaries (`--thinking-display summarized`) when Claude Code knows the flag |
| src/agent/codex-protocol.ts | 05deefb0a43a | src/agent/codex-protocol.ts | comments reworded (no old project name); a `turn/completed` whose turn failed (usage limit, quota) is a failed turn with its reason |
| src/agent/codex-sandbox.ts | 05deefb0a43a | src/agent/codex-sandbox.ts | unchanged |
| src/agent/codex.ts | 05deefb0a43a | src/agent/codex.ts | dropped the container privilege drop; comments reworded (no old project name); no OPENAI_API_KEY required (Codex can use its own sign-in) |
| src/agent/compat.ts | 05deefb0a43a | src/agent/compat.ts | unchanged |
| src/agent/index.ts | 05deefb0a43a | src/agent/index.ts | dropped the hermes runner and the container privilege drop |
| src/agent/kimi-tree.ts | 05deefb0a43a | src/agent/kimi-tree.ts | unchanged |
| src/agent/kimi-usage.ts | 05deefb0a43a | src/agent/kimi-usage.ts | unchanged |
| src/agent/kimi.ts | 05deefb0a43a | src/agent/kimi.ts | dropped the container privilege drop and lent-home usage read; a turn with no events says what kimi printed (its quota or rate-limit error) |
| src/agent/mcp-bridge.ts | 05deefb0a43a | src/agent/mcp-bridge.ts | comment reworded (no old project name); fills `${VAR}` placeholders from the agent's env (`expandEnv`) |
| src/agent/run-once.ts | 05deefb0a43a | src/agent/run-once.ts | unchanged |
| src/agent/types.ts | 05deefb0a43a | src/agent/types.ts | `helper` and `waiting_for_helpers` events; `rate_limit` event; optional `steer` on an agent; optional `interrupt` |
| src/config/boolean-token.ts | 05deefb0a43a | src/config/boolean-token.ts | unchanged |
| src/config/custom-base-url.ts | 05deefb0a43a | src/config/custom-base-url.ts | unchanged |
| src/config/env-validator.ts | 05deefb0a43a | src/config/env-validator.ts | a Basecamp board needs the app's token command or a fixed key; a GitHub board needs the app's GitHub token command and `status_field_id` |
| src/config/env.ts | 05deefb0a43a | src/config/env.ts | `FORGE_BASECAMP_TOKEN_COMMAND` and `FORGE_GITHUB_TOKEN_COMMAND` (the app's token commands) |
| src/config/index.ts | 05deefb0a43a | src/config/index.ts | dropped custom-workflows exports (always on in the app) |
| src/config/loader.ts | 05deefb0a43a | src/config/loader.ts | unchanged |
| src/config/model-id.ts | 05deefb0a43a | src/config/model-id.ts | unchanged |
| src/config/provider-table.ts | 05deefb0a43a | src/config/provider-table.ts | unchanged |
| src/config/providers.ts | 05deefb0a43a | src/config/providers.ts | unchanged |
| src/config/resolver.ts | 05deefb0a43a | src/config/resolver.ts | unchanged |
| src/config/schema.ts | 05deefb0a43a | src/config/schema.ts | `agent.helper_wait_ms` (default 60 min); `board.columns`; `tracker.promote` from Forge 7f02afe2a; `tracker.status_field_id` (GitHub); `agent.roles` (Forge Desktop: a provider and model per stage); `tracker.team_id` (Linear with no project) |
| src/config/watcher.ts | 05deefb0a43a | src/config/watcher.ts | unchanged |
| src/mcp/builders.ts | 05deefb0a43a | src/mcp/builders.ts | passes the Basecamp board's account through |
| src/mcp/config.ts | 05deefb0a43a | src/mcp/config.ts | only the Linear tools, or the Basecamp tool (`basecamp-api-server.ts`, account and the app's token command, no token), or the GitHub tool (`github-graphql-server.ts`, the app's token command, no token); run by the engine's own Node; the Linear key is a `${LINEAR_API_KEY}` placeholder, never written |
| src/mcp/handler-log.ts | 05deefb0a43a | src/mcp/forge-pipeline/handler-log.ts | moved from mcp/forge-pipeline/handler-log.ts |
| src/mcp/linear-graphql-server.ts | 05deefb0a43a | src/mcp/linear-graphql-server.ts | imports handler-log from its new path |
| src/observability/index.ts | 05deefb0a43a | src/observability/index.ts | dropped the terminal dashboard export |
| src/observability/logger.ts | 05deefb0a43a | src/observability/logger.ts | unchanged |
| src/observability/metrics.ts | 05deefb0a43a | src/observability/metrics.ts | unchanged |
| src/observability/secret-env-names.ts | 05deefb0a43a | src/observability/secret-env-names.ts | unchanged |
| src/observability/secret-redact.ts | 05deefb0a43a | src/observability/secret-redact.ts | unchanged |
| src/observability/secret-scan.ts | 05deefb0a43a | src/observability/secret-scan.ts | unchanged |
| src/observability/secret-spec.json | 05deefb0a43a | src/observability/secret-spec.json | unchanged |
| src/observability/secret-spec.ts | 05deefb0a43a | src/observability/secret-spec.ts | unchanged |
| src/observability/types.ts | 05deefb0a43a | src/observability/types.ts | activity, helpers, recent lines; usage limits (`limits`, `waitingForLimit`) |
| src/orchestrator/backlog-promotion.ts | 7f02afe2a | src/orchestrator/backlog-promotion.ts | comments say "workflow file" and drop the other tracker's marker note; its tests came with it |
| src/orchestrator/claim-gate.ts | 05deefb0a43a | src/orchestrator/claim-gate.ts | unchanged |
| src/orchestrator/cost-ceiling.ts | 05deefb0a43a | src/orchestrator/cost-ceiling.ts | unchanged |
| src/orchestrator/dispatch-issue.ts | 05deefb0a43a | src/orchestrator/dispatch-issue.ts | dropped QA bound counters; passes `helperWaitMs`; starts each card's activity line; asks the worker to end after its turn once stopped; picks the agent for the card's stage (`agentForState`) and passes `roleOf` to the worker; remembers a refused claim (`noteClaimRefused`); records whose account the run uses (`limitKey`); hands-on callbacks per run (waiting for the person keeps the run from looking stalled); a step the person picked runs once in the prompt (`next-step.ts`) |
| src/orchestrator/dispatcher.ts | 05deefb0a43a | src/orchestrator/dispatcher.ts | comments reworded (no old project name); `effectiveAgentLimit`; cards whose claim was refused rank last for 10 minutes (`claimRefused`); a card waiting for a usage limit holds no slot; cards of a limited account aren't started (`limited`); parked cards are skipped |
| src/orchestrator/index.ts | 05deefb0a43a | src/orchestrator/index.ts | dropped deployment, hosted-app and stamped-repo exports |
| src/orchestrator/orchestrator.ts | 05deefb0a43a | src/orchestrator/orchestrator.ts | dropped factory build completion, QA bound and deployment checks; the Backlog sweep (`maybePromoteBacklog`) from Forge 7f02afe2a; dispatch counts against `effectiveAgentLimit` (the Mac-wide ceiling); the poll loop runs the leftover sweep (`workspace/leftover-sweep.ts`); cards of an account at a usage limit aren't started (`orchestrator/usage-limits.ts`); `steer` sends the person's message to a running card's agent; `takeWheel` / `handBack` (hands-on.ts); the runaway guard (`workspace/runaway-guard.ts`) runs each poll, its stopped cards aren't started, Start releases them; the empty-poll diagnostic names the team when there's no project; parked cards load at start and are dropped when the board moves them (`parking.ts`); steps picked from the board load at start |
| src/orchestrator/reconciler.ts | 05deefb0a43a | src/orchestrator/reconciler.ts | unchanged |
| src/orchestrator/refetch-dispatch.ts | 05deefb0a43a | src/orchestrator/refetch-dispatch.ts | comment reworded (no old project name); re-dispatch counts against `effectiveAgentLimit`; releases only the reservation it owns (a usage-limit wait keeps the attempt number) |
| src/orchestrator/retry-queue.ts | 05deefb0a43a | src/orchestrator/retry-queue.ts | unchanged |
| src/orchestrator/session-guard.ts | 05deefb0a43a | src/orchestrator/session-guard.ts | unchanged |
| src/orchestrator/snapshot.ts | 05deefb0a43a | src/orchestrator/snapshot.ts | activity, helpers, recent lines, usage windows; usage limits |
| src/orchestrator/turn-telemetry.ts | 05deefb0a43a | src/orchestrator/turn-telemetry.ts | the plain activity line, helpers and usage windows from agent events; passes `shouldStop`; a run that gets going ends its account's usage limit |
| src/orchestrator/types.ts | 05deefb0a43a | src/orchestrator/types.ts | dropped factory build report, QA bound and known-issues fields; `helperWaitMs`; `activity`, `helpers`, `recent` on running cards; `rateLimits`; `backlogPromotion` from Forge 7f02afe2a; `agentLimit`, `agentForState`, `roleOf` (Forge Desktop: the Mac-wide ceiling and roles); `claimRefused`; `usageLimits`, `limitKey`; `parked` state and `parking` store; `stageRuns` |
| src/orchestrator/worker-outcomes.ts | 05deefb0a43a | src/orchestrator/worker-outcomes.ts | a failed run that says why (a lapsed sign-in) goes on the retry queue with its reason, for every agent; a usage limit waits for its reset with the same attempt (never retried as a failure, never given up); a parked run gets no continuation and no retry |
| src/orchestrator/workpad-parser.ts | 05deefb0a43a | src/orchestrator/workpad-parser.ts | unchanged |
| src/orchestrator/workspace-gc.ts | 05deefb0a43a | src/orchestrator/workspace-gc.ts | unchanged |
| src/orchestrator/workspace-lock-gate.ts | 05deefb0a43a | src/orchestrator/workspace-lock-gate.ts | unchanged |
| src/orchestrator/workspace-periodic-sweep.ts | 05deefb0a43a | src/orchestrator/workspace-periodic-sweep.ts | unchanged |
| src/orchestrator/workspace-startup-sweep.ts | 05deefb0a43a | src/orchestrator/workspace-startup-sweep.ts | unchanged |
| src/process/process-tree.ts | 05deefb0a43a | src/process/process-tree.ts | unchanged |
| src/process/procfs.ts | 05deefb0a43a | src/process/procfs.ts | falls back to the macOS process table (ps-table.ts) where /proc is missing |
| src/process/parent-watch.ts | new | | the engine shuts down when the app that started it (`FORGE_APP_PID`) is gone (checked every second) |
| src/process/engine-takeover.ts | new | | a starting engine stops a leftover engine (app gone) still running in its folder: one engine per folder |
| src/process/ps-table.ts | new | | macOS process table (Forge reads Linux /proc only) |
| src/process/leftovers.ts | new | | finds processes left running in card folders by cwd (`lsof`): detached, no terminal; stops them; `rootForms` shared with engine-takeover.ts |
| src/process/thinking-display.ts | new | | asks once per command whether Claude Code knows `--thinking-display summarized` (so Thought rows have words to open) |
| src/process/run-tree.ts | 05deefb0a43a | src/process/run-tree.ts | unchanged |
| src/server/http-utils.ts | 05deefb0a43a | src/server/http-utils.ts | unchanged |
| src/server/index.ts | 05deefb0a43a | src/server/index.ts | exports the local pieces only (the hosted router stays in Forge) |
| src/server/orchestrator-controls.ts | 05deefb0a43a | src/server/orchestrator-controls.ts | IntendedStateRepo from ./types (local store, no database); Stop answers at once and drains in the background, intent saved as stopped right away |
| src/server/state-json.ts | 05deefb0a43a | src/server/state-json.ts | dropped the hosted analytics transformer; activity, helpers, recent lines; usage limits |
| src/server/types.ts | 05deefb0a43a | src/server/types.ts | kept only the status types; IntendedStateRepo defined here (local store, no database) |
| src/telemetry/infer-issue-type.ts | 05deefb0a43a | src/telemetry/infer-issue-type.ts | unchanged |
| src/telemetry/types.ts | 05deefb0a43a | src/telemetry/types.ts | TicketStatus written out instead of read from the database schema |
| src/tracker/index.ts | 7f02afe2a | src/tracker/index.ts | exports `GitHubTracker` |
| src/tracker/basecamp.ts | 7f02afe2a | src/tracker/basecamp.ts | `fetchBoard` (basecamp-board.ts); user agent names Forge Desktop; exports `createCommandTokenFn`; `fetchColumns` (the columns setup mapped) |
| src/tracker/basecamp-claim.ts | 7f02afe2a | src/tracker/basecamp-claim.ts | unchanged |
| src/tracker/basecamp-errors.ts | 7f02afe2a | src/tracker/basecamp-errors.ts | unchanged |
| src/tracker/basecamp-normalize.ts | 7f02afe2a | src/tracker/basecamp-normalize.ts | a card's state is the canonical column name whatever its case; `Label:` lines are found in Basecamp's HTML (a block's end is a new line) |
| src/tracker/basecamp-paginate.ts | 7f02afe2a | src/tracker/basecamp-paginate.ts | unchanged |
| src/tracker/basecamp-reads.ts | 7f02afe2a | src/tracker/basecamp-reads.ts | unchanged |
| src/tracker/basecamp-token-provider.ts | 7f02afe2a | src/tracker/basecamp-token-provider.ts | `createCommandTokenFn`: the token comes from the app's `--basecamp-token`; `service` names whose sign-in lapsed (GitHub reuses the provider) |
| src/tracker/basecamp-writes.ts | 7f02afe2a | src/tracker/basecamp-writes.ts | unchanged |
| src/tracker/linear-claim.ts | 05deefb0a43a | src/tracker/linear-claim.ts | unchanged |
| src/tracker/linear-errors.ts | 05deefb0a43a | src/tracker/linear-errors.ts | unchanged |
| src/tracker/linear-normalize.ts | 05deefb0a43a | src/tracker/linear-normalize.ts | unchanged |
| src/tracker/linear-paginate.ts | 05deefb0a43a | src/tracker/linear-paginate.ts | unchanged |
| src/tracker/linear-progress.ts | 05deefb0a43a | src/tracker/linear-progress.ts | filters by project or team (Linear with no project: `linear-scope.ts`); `fetchColumns` (the team's states) |
| src/tracker/linear-reads.ts | 05deefb0a43a | src/tracker/linear-reads.ts | terminal reads filter by project or team (Linear with no project: `linear-scope.ts`) |
| src/tracker/linear-writes.ts | 05deefb0a43a | src/tracker/linear-writes.ts | unchanged |
| src/tracker/linear.ts | 05deefb0a43a | src/tracker/linear.ts | comment reworded (no old project name); `fetchBoard`; candidates filter by project or team (Linear with no project: `linear-scope.ts`) |
| src/tracker/memory.ts | 05deefb0a43a | src/tracker/memory.ts | optional `columns` (a board with only some columns, for tests) |
| src/tracker/types.ts | 05deefb0a43a | src/tracker/types.ts | `BoardCard` (with labels and unfinished blockers), optional `fetchBoard`; `TrackerConfig.team_id`; optional `fetchColumns` |
| src/worker/issue-state-checker.ts | 05deefb0a43a | src/worker/issue-state-checker.ts | returns `handoff` when the card moved to another role's stage |
| src/worker/prompt-renderer.ts | 05deefb0a43a | src/worker/prompt-renderer.ts | unchanged |
| src/worker/runner.ts | 05deefb0a43a | src/worker/runner.ts | the lead waits for its helpers: timeouts pause, `helperWaitMs` limit, plain note on the card; a failed turn keeps the agent's reason as the run's `error`; `shouldStop` ends the run after the current turn; a card that moves to another role's stage ends the run (`handoff`) so that role's agent picks it up; Forge Desktop: `nextPrompt`; the MCP config is written for every card (the person's own servers), not only when the board has a tracker tool (the person's message is the next turn while they hold the wheel) and `personStopped` (a turn they stopped isn't a failure); the run ends when the agent leaves a park note (`park-note.ts`) |
| src/worker/usage.ts | 05deefb0a43a | src/worker/usage.ts | unchanged |
| src/workspace/cleanup.ts | 05deefb0a43a | src/workspace/cleanup.ts | unchanged |
| src/workspace/copy-assets.ts | 05deefb0a43a | src/workspace/copy-assets.ts | runs the signing check after writing the identity; mirrors nested skills (code-review-nuclear, code-review-fix) to the top of `.claude/skills/`; turns off Claude Code's commit/PR attribution in the card's local settings; `excludeFromGit` exported for `person-mcp.ts` |
| src/workspace/git-identity.ts | 05deefb0a43a | src/workspace/git-identity.ts | SSH signing (`FORGE_GIT_SIGNING_FORMAT=ssh`); `verifyWorkspaceSigning` (a test signature before a card starts; unsigned only when chosen); SSH keys sign with `ssh-keygen` whatever the person's global `gpg.ssh.program`, and the test commit skips the person's hooks, saying git's own words when it fails; a GPG key that expired or was revoked gets a plain line (the day, gpg's renew command, Forge's key) read from gpg itself (`expiredKeyLine`) |
| src/workspace/inode-pressure.ts | 05deefb0a43a | src/workspace/inode-pressure.ts | unchanged |
| src/workspace/lock.ts | 05deefb0a43a | src/workspace/lock.ts | stale-lock reclaim takes turns through a `.reclaiming` gate (fixes a race where two acquirers both held the lock) |
| src/workspace/manager.ts | 05deefb0a43a | src/workspace/manager.ts | dropped remote (SSH) workspaces and the container ownership hand-off; `acquireLock` stops a card's leftover processes after taking the lock and before releasing it; `writeMcpConfig` adds the person's own MCP servers (`person-mcp.ts`) and shares them with the session terminal |
| src/workspace/runaway-guard.ts | new | | stops a card whose folder grew more than 5 GB in one run, or the one that grew most when the disk is under 10% free; holds it until it moves or Start is pressed |
| src/workspace/leftover-sweep.ts | new | | stops dev servers left running in card workspaces: at a run's start and end, and every 3 minutes for cards no live run holds, in every project's card folders under `FORGE_HOME` |
| src/workspace/mcp-config.ts | 05deefb0a43a | src/workspace/mcp-config.ts | written readable only by the person (it can hold the person's own servers' keys) |
| src/workspace/person-mcp.ts | new | | the person's own MCP servers for a folder Forge runs Claude Code in: user scope, the folder's `.mcp.json`, and the `~/.claude.json` project entries of every checkout of the same GitHub repo (a card's clone and a session's worktree of Forge's clone never match by path); the session terminal's `.mcp.json`, approved, kept out of git, only in Forge's own checkouts; `repoFromRemote` (moved from `sessions/conductor.ts`) |
| src/workspace/orphan-reaper.ts | 05deefb0a43a | src/workspace/orphan-reaper.ts | unchanged |
| src/index.ts | new | | the engine as the app runs it (the tracker from `tracker-factory.ts`) (env in, ready line out, drain on SIGTERM); reads the board on start, every poll interval and on refresh; serves the workpad; moves a card for the person, then polls; turns on the Backlog sweep from `tracker.promote`; `FORGE_ENGINE_HOME` (one engine per project); roles (`agent/roles.ts`); the Mac-wide ceiling (`orchestrator/shared-slots.ts`); logs the leftover processes a run's lock stops; `FORGE_ENGINE_MODE=sessions` runs the sessions host instead; passes `tracker.team_id` on; moves into a column the board doesn't have are refused (`tracker/board-columns.ts`); parked cards kept in forge.sqlite; Next step (`orchestrator/next-step.ts`); shuts down when the app is gone (`process/parent-watch.ts`); replaces a leftover engine of its folder before opening the store (`process/engine-takeover.ts`); stops its agents' leftover dev servers on the way out |
| src/agent/usage-limit.ts | new | | reads a usage, spend or rate limit (and its reset time) from Claude Code, Codex, OpenRouter and Kimi failure texts |
| src/orchestrator/usage-limits.ts | new | | a card whose account hit a usage limit waits for the reset (no retry used, no slot held), then goes again |
| src/agent/roles.ts | new | | roles: each role's agent gets only its own account (`FORGE_ROLE_<n>_…`), and the router picks the agent by the card's stage |
| src/orchestrator/shared-slots.ts | new | | the ceiling on agents across every engine on the Mac: each engine publishes its count in a shared folder |
| src/server/local-api.ts | new | | the local API: 127.0.0.1, launch token, HTTP + live WebSocket; `GET /api/v1/cards/<id>/workpad`; `POST /api/v1/cards/<id>/move` (Start, Merge, Ask for changes); `POST /api/v1/stop` answers at once; `POST /api/v1/cards/<id>/message` steers a running card; `POST /api/v1/cards/<id>/stop-turn` and `/hand-back`; `POST /cards/<id>/next-step` (Next step) |
| src/server/engine-state.ts | new | | the one state object the app shows (with the disk's free space and the cards the runaway guard stopped) |
| src/store/local-store.ts | new | | the engine's SQLite file (Start/Stop intent, finished runs); parked cards; steps picked from the board |
| src/worker/helper-wait.ts | new | | the lead waits for its helpers (`HelperWatch`, the limit message) |
| src/orchestrator/activity.ts | new | | one plain line per card, the lead's helpers |
| src/orchestrator/board-reader.ts | new | | the board: every card in the columns, with live activity; the person's moves (Backlog to Todo, Human Review to Merging or Rework); names the tracker in its problems (Linear, Basecamp, GitHub); reads an HTML workpad; a running card's agent session id and folder (card sessions); `hands_on` per running card; `present` (the board's real columns) and no move into a missing column; `parked` per card; `card(id)` |
| src/orchestrator/hands-on.ts | new | | take the wheel of a running card: the run waits for the person's messages until they hand it back |
| src/tracker/linear-board.ts | new | | the board's Linear read, with each card's pull request, labels and unfinished blockers; by project or team |
| src/orchestrator/next-step.ts | new | | Next step: the person picks a card's next stage; a column moves it, none runs that stage here once, and it parks again |
| src/orchestrator/parking.ts | new | | "Waiting on you": a card whose next stage has no column stays put, kept in forge.sqlite, skipped at dispatch until the board moves it |
| src/worker/park-note.ts | new | | the agent's park note `.forge/parked`, read once when a turn ends |
| src/tracker/board-columns.ts | new | | the columns the board really has (cached 5 minutes); refuses a move into a missing one before the tracker is called |
| src/tracker/linear-scope.ts | new | | which cards a Linear board covers: one project, or the whole team when no project was picked |
| src/tracker/basecamp-board.ts | new | | the board's Basecamp read: every column, Backlog labels and pull requests from comments, kept per card until it changes |
| src/tracker/rich-text.ts | new | | Basecamp's HTML comments as the Markdown the window reads |
| src/tracker-factory.ts | new | | builds Linear, Basecamp or GitHub from the workflow file (adapted from Forge's `src/tracker-factory.ts` at 7f02afe2a: the token comes from the app) |
| src/mcp/basecamp-api-server.ts | new | | the agents' `basecamp_api` tool: one request per call, the app's short-lived token, paths kept inside the account |
| src/mcp/github-graphql-server.ts | new | | the agents' `github_graphql` tool: one GraphQL call each, the token from the app's `--github-token`, kept in memory |
| src/tracker/github.ts | new | | GitHub Issues on a GitHub project: Status field = column; reads, claims (assignees), moves (adds the issue to the project first), comments; `fetchColumns` (the Status options setup mapped) |
| src/tracker/github-queries.ts | new | | the GraphQL it sends, and how an issue becomes a card (labels, closing pull request, open blockers) |
| src/tracker/marks.ts | new | | what others see: the marks check every guard uses, the plain user agent, the `marks` settings and the note after the lead's instructions (pull request label, Keep Forge invisible) |
| src/workspace/marks-guard.ts | new | | Keep Forge invisible in a card's folder: Claude Code's PreToolUse hook and git's pre-push hook, checking pushes and `gh` writes |
| src/marks-guard.ts | new | | the guard's entry, run by those two hooks |
| src/worker/branch.ts | new | | the card's branch: Workflow Studio's prefix plus the card id, else the tracker's; a card in flight keeps its branch |
| src/sessions/types.ts | new | | sessions: what a session, chat, turn and event are (docs/design/sessions.md) |
| src/sessions/store.ts | new | | the sessions host's SQLite file: sessions, chats, turns, events (one can be dropped), the outbox; secret workspace values masked in everything it writes (`redact`) |
| src/sessions/claude-chat.ts | new | | one chat's long-lived `claude -p` (stream-json both ways): steer by writing mid-turn (each message echoed back once read, `--replay-user-messages`), interrupt, live model and permission mode, questions and plans routed back, resume; the person's own MCP servers with `--mcp-config`, never `--strict-mcp-config` |
| src/sessions/recorder.ts | new | | Claude Code's lines as the chat's events: text as it's written, folded tool calls with one-line summaries, results cut to a preview, questions, plans and permissions; a steer's delivery state, an event taken back out |
| src/sessions/chats.ts | new | | every chat's turns: start, steer (sending, then delivered when echoed back, or Not delivered when the agent is silent and runs no tool for 10 s, with Retry), queue (its texts shown at once), stop (closes what the agent asked; closes an agent that doesn't stop in 5 s or has unread messages), answer (a message typed while the agent asks is the answer), settings; a snapshot before and after each turn; recovery after a restart; asks for thinking summaries when Claude Code knows the flag; each chat gets the person's own MCP servers (`mcpConfigFor`) |
| src/sessions/checkpoints.ts | new | | per-turn changes, going back to before a turn (files and the agent's transcript cut there) |
| src/sessions/workspace-setup.ts | new | | workspace setup for sessions: git-ignored files copied into a new session's folder (inside the checkout only, never over a tracked file), the setup and cleanup scripts (login shell, workspace env, output kept masked), secret values masked (docs/design/workspace-settings.md) |
| src/sessions/git.ts | new | | the session's folder (a worktree on its own branch from `origin/<base>`), snapshots to private refs, the diff against the base, the gh account that reaches the repo; an existing branch in its own folder, a branch name no other branch has, the repo's branches |
| src/sessions/github.ts | new | | the session's pull request in one GraphQL call (mergeable, merge state, review decision, required checks, unresolved threads per file), the one merge status the Changes panel shows (`mergeStatus`), its review threads, the merge, Update branch (`updatePullRequestBranch`) and ready for review |
| src/sessions/host.ts | new | | the sessions host: make, list, archive, restore and merge sessions (a card's or an imported session is only hidden, never its folder; unarchive brings the folder back from the repo it came from (the person's checkout, Conductor's repo, another session's of the same repo, else Forge's clone; the one holding its saved files first), prunes a folder deleted by hand, and says plainly when the branch is gone); rename the branch here and on GitHub (refused with an open PR); update the branch, ready for review, push for a hand-made PR; changes, pull request, review comments, revert; a typed or existing branch for a new session, and the branches to pick from; each chat's queued messages in its view; workspace setup per new session (files copied, setup script before the first message, cleanup script on archive, workspace env for agents); the person's own MCP servers for a session's folder, written under the host's folder (`mcpConfigFor`) |
| src/sessions/conductor.ts | new | | import from Conductor: its database read immutable, open workspaces as sessions in place, chats with their history and Claude Code session ids; scoped to one repo, one row per Conductor workspace, imports only the picked ones into one workspace; reads SSH host-alias remotes; `repoFromRemote` now lives in `workspace/person-mcp.ts`; keeps each import's repo (`root`), and `conductorRoot` finds it for imports made before that |
| src/sessions/api.ts | new | | the sessions host's local API (127.0.0.1, launch token, HTTP + live WebSocket); `POST /api/v1/workspaces/<id>/setup` (memory only); long pastes in a message; Retry on a message that wasn't delivered |
| src/sessions/attachments.ts | new | | pictures in a message: kept as files, one `[image: <path>]` line each, image blocks for Claude Code; long pastes as .txt files (`[text: <path>]`), sent to Claude Code as a text block with the whole paste |
| src/sessions/cards.ts | new | | card sessions: the cards running in every engine, each followed from its Claude Code transcript as a session (the same recorder a chat uses); the person's mid-turn steers from Claude Code's queue lines, sending then delivered; rebuilt from the transcript on every follow so a restart shows nothing twice |
| src/sessions/main.ts | new | | the sessions host's entry (`FORGE_ENGINE_MODE=sessions`); shuts down when the app is gone (`process/parent-watch.ts`); replaces a leftover host first (`process/engine-takeover.ts`); stops leftover dev servers in `folders/` on the way out |
| Nov 9, 2026 (what others see) | | | `config/schema.ts` gains `marks`; `worker/runner.ts` takes the branch from `branch.ts`; `worker/helper-wait.ts` says "This run stopped"; `orchestrator/workpad-parser.ts` reads `## Workpad` and the older heading; the three `mcp/` servers refuse marked writes when invisible and GitHub/Basecamp send the plain user agent (also `tracker/basecamp.ts`, `tracker/github.ts`); `workspace/copy-assets.ts` installs the guard; `index.ts` wires it; `workflow/*.md` and the skills lose the words agents could repeat |

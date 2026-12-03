---
name: forge-desktop-change
description: Use before any change in Forge Desktop. The loop that keeps the repo clean.
---

# Making a change in Forge Desktop

## Before
1. Read [AGENTS.md](../../../AGENTS.md) and the doc for the area you're touching ([docs/INDEX.md](../../../docs/INDEX.md)).
2. Check [docs/exec-plans/active/](../../../docs/exec-plans/active/scaffold.md): is this the next step? Don't jump ahead.
3. One clone needs `make hooks` once (identity from `.env`).
4. Read the Lessons below. They are mistakes already made once in this repo.

## During
- Swift: put code in the right folder (App / UI / Core / EngineHost). `make format` before committing.
- Engine: only files from the import list, copied at one Forge commit, each with a row in
  `engine/PROVENANCE.md`. `make engine-fix` then `make engine`.
- Prefer the simpler design. Delete before adding.

## After
- `make check` green, then land it (docs/HARNESS.md "Landing a change").
- Update the plan's Progress checklist and QUALITY_SCORE.md if an area changed.
- Learned something reusable about this repo (code, build, tests, engine)? Add it below under
  Lessons, in the same pull request. Lessons about one person's machine or accounts stay out.
- Same mistake twice? Add a rule to `tools/lint/forge-lint.py` with a canary in `CANARIES`.

## Lessons

### App checks and launches
- A check launch of the app (`--window-check`) must set itself to `.accessory` and see-through, or it
  flashes a window on the person's screen; launched hidden with `open -j` it gets napped and never reports.
- Preflight can leave `--window-check` copies running from `build/`. They share the bundle id, can take
  over `open -a Forge`, and ignore SIGTERM. After a run, kill only those:
  `pgrep -f "build/app.noindex/Forge.app/Contents/MacOS/Forge --window-check"`.
- Never call `NSApp.terminate` from a main-queue block (dispatch source, `DispatchQueue.main.async*`,
  a @MainActor Task): it waits for `reply(toApplicationShouldTerminate:)` on the main queue and hangs
  forever. Use `AppDelegate.quitSoon()`; preflight checks quit-by-itself and quit-on-SIGTERM.
- Updater code must handle `NSApp` being nil (CLI modes like `--update-now`).
- `NSWorkspace.icon(forFile:)` and `NSImage(named: applicationIconName)` return the blank icon on the
  first launch after a rebuild: checks retry or read the .icns directly.
- Stage Manager and the Dock get an app's icon from macOS by bundle id; Finder and `NSWorkspace.icon(forFile:)`
  get it by path. macOS 26 keeps the bundle-id picture: a new version, a new icon file, an asset catalog
  or `lsregister -f` don't replace it. A blank white tile in Stage Manager is that cache. Check icons by
  bundle id (`SystemIcon.state`), test icon changes on a copy with a new bundle id, and clear the cache
  with `notifyutil -p com.apple.iconservicesd.clearCache.immediately` (Forge does it at launch when stale).
- macOS 26 shrinks any icon picture that doesn't sit on its icon grid (squircle 824/1024 of the canvas)
  onto a light plate. The small SVG's 16/32 px art is drawn bigger, so the iconset ships 64 to 1024 px.

### Swift
- New `SetupChoices` fields must be Optional: synthesized Decodable throws on a missing key, and
  `load()` would silently reset the whole setup.
- A new agent sign-in method is a new `SetupChoices.Worker` case, so old settings decode unchanged.
  Route every `switch` on Worker (WorkerCheck, RepoReader, SetupProbe, EngineSettings, AgentSignIn, SetupApply).
- `guard x || (await f())` doesn't compile (async in an autoclosure): compute into a `let` first.
- A memberwise init with a `private` stored property becomes private: give new SetupFrame params
  `var ... = default`.
- Big UI rewrite: delete the old view files first and build; the compiler's errors list every call site
  of the removed components. Add selftest checks in `Sources/App/Checks.swift` for each new pure rule
  (old settings JSON must still decode: include the required Bool fields, or it fails for the wrong reason).
- An `NSViewRepresentable.sizeThatFits` gets an unlimited (or NaN) width whenever a stack or a lazy list weighs its
  children, and `Int(width)` on it traps (0.2.41 crashed opening a chat, `RichMessage`): treat a non-finite width
  like `nil` and clamp it before any `Int(...)`, and never return it as the size. `CopyChecks.chatLayoutChecks` asks
  each representable at `.infinity` through `NSHostingController.sizeThatFits(in:)`; add a new one there.

### Screens
- A picker filled from an API needs a loading state, an empty state with the fix (a link to make one, a
  re-check) and the real error. A lone "Choose…" over an empty list with a grey Continue blocked a new user on
  setup's GitHub project step with nothing saying why. Test the states with a pure `listState`.
- GitHub's GraphQL can answer with `data` and `errors` together: an organization with OAuth app access
  restrictions or SAML fails only its own part. `GitHubProjectsAPI.graphql` throws on any error, so lists that
  span organizations read `answer()` and drop only the failed paths (`projectList`), naming what was hidden.
- Colours, fonts and controls come only from `Theme.swift` and `Controls.swift`. Never stock
  `.accentColor`, `.green` or system fonts.
- A vertical divider `Rectangle().frame(width: 1)` inside an HStack stretches the row to fill its
  parent: give the HStack a fixed height. Top-bar buttons need `.lineLimit(1).fixedSize()` or they
  wrap at 1200 px.
- A `.plain` TextField/SecureField draws its placeholder in the field's foreground colour: use
  `forgeField(hint:empty:)`, not `prompt:`.
- A child that won't shrink (`.fixedSize()`, like `Chip`) inside a fixed-width pane makes the pane wider than its
  frame, and SwiftUI centres the extra over the neighbouring pane (the Changes panel's long branch chip covered the
  chat's message box). Let it shrink (`Chip(fits: true)`), and prove a pane fits with
  `NSHostingController(rootView:).sizeThatFits(in:)` in the selftest (`SessionPolishChecks.swift`).
- `ViewThatFits` uses its LAST option when none fits, and that one overflows its column. A control added to a row
  that already only just fits (the composer with two chats side by side) needs a last tier that moves it into a menu
  (Skills goes into the + menu there). Check `14-sessions-side-by-side` after any composer change.
- A selftest can't read a SwiftUI screen's words through accessibility: with no assistive app attached, an
  `NSHostingView`'s `accessibilityChildren()` is empty (and AX on its own process needs a trust prompt). To check what a
  screen says, draw it off screen tall enough that nothing sits below the fold and read it back with Vision
  (`Checks.readScreen`, about half a second a screen). `Checks.noRawWorkflowChecks` does it for every screen.
- `--render-screens` draws 1200x800 with fake traffic lights, and prominent buttons come out grey
  (the window isn't key). Don't "fix" the colour, and say the live title bar is unproven.

- `Text("#\(n)")` with an `Int` is a localized key: it draws `#1,288`. Use `Text(verbatim:)` for numbers people copy
  (PR numbers, ids), and in `confirmationDialog` titles.
- A `.borderlessButton` `Menu` tints its label with the accent colour (amber): an amber label on an amber background
  vanishes. Draw the label under the menu (`.background { … .overlay(Image) }`) with a clear, framed menu label on top.
- A SwiftUI `DragGesture` on a strip that overlaps AppKit-backed neighbours (List, ScrollView, TextField, the
  transcript) never gets the mouse, though it works in a test view of plain colours. Pane dividers use an AppKit
  strip (`DividerHandle` in SidebarLayout.swift: mouseDown/Dragged/Up, a cursor rect). Prove a resize with
  `Offscreen.drag` on the whole screen, not on the divider alone.
- Driving SwiftUI with synthetic mouse events off screen: send each event with `window.sendEvent` one at a time,
  each with its own `eventNumber` and a later `timestamp`, and run the loop ~30 ms between them (`Offscreen.drag`
  in PaneChecks.swift). Posting them to the queue first, or all with `eventNumber: 0`, delivers nothing to a gesture.
- `ForgeButton` is `.fixedSize()`: in a row that can get narrow it overflows and the pane clips it. Give such rows
  tiers in a `ViewThatFits` (full title, short title, icon; the last tier's label truncates), like `PRRow`, and check
  the pane at its narrowest, usual and widest width (`Checks.panelFitChecks`).
- Every pane header on the Sessions screen is a `PaneHeader` (one height, `SessionsLayout.headerHeight`, its 1 pt
  line at the bottom). Anything that can appear above a header (a problem line) overlays under it instead, or the
  lines stop meeting. `Checks.headerLineChecks` finds each pane's line in the pixels and compares their y.
- A list row's fill means "open" only; hover gets a fainter wash of its own (`SessionList.Look`). Never reuse the
  selected fill for hover: two filled rows read as two selections.
- The main window's minimum width is 1100 (`RootView`): a render narrower than that overflows every screen; it's not
  a layout bug.
- A screen that loads per project must key its loader on the project: `.task(id: model.viewedProject)`, never a
  plain `.task`. Opening another workspace from the Orchestrator's own top bar keeps `screen` the same, so SwiftUI
  keeps the same view and a plain `.task` never runs again: the new project's engine was never started and the
  screen read “Reading your board…” forever. `Checks.boardFollowsSwitch` proves it in an off-screen window (only a
  window runs `.task`, `ImageRenderer` doesn't). Anything that waits on an
  engine also needs a time limit that says so on screen (`AppModel.watchBoard`).

- A `List` whose rows switch between two shapes (`if header { … } else { … }` per row) drew a 5,000-line diff 3-4x
  slower (0.10 s to 0.37 s here, over the 2 s budget on CI). Keep the hot list's rows one shape and give a variant
  its own `List` (`DiffLines` with `files`). `--transcript-check` catches it; compare with the installed app.
- A drawn view keeps working on the run loop after its first frame (a 12,000-turn chat: 1 to 2 s on a slow Mac,
  tearing down and finishing rows). A timing check that draws one view after another must drain the run loop first
  (`TranscriptCheck.settle()`), or the next view's time pays for the last one: the 5,000-line diff read 0.2 s or
  1.1 to 2.2 s on CI depending on where that work landed, and failed the 2 s budget twice (0.2.34, 0.2.39).
- A selftest can click a drawn view: an off-screen borderless window, then `NSApp.postEvent(mouseUp, atStart: false)`
  BEFORE `window.sendEvent(mouseDown)`. A press on selectable text tracks the mouse until it's let go, so sending the
  release after the press hangs the selftest forever (`Checks.linkClickChecks`). Never click anything that opens
  another app (Finder, a browser): that puts a window on the person's screen.
- Links in the chat are `AttributedString.link` runs, followed through the `openURL` environment that
  `opensFileLinks(_:root:)` sets on a transcript; Markdown parts are cached per text AND worktree, so a view without
  a worktree never gets links.

- Text sizes are `TextSize` tokens only (`Typography.swift`); the font helpers take no numbers. A size that reads the
  zoom inside an AppKit view (`NSViewRepresentable`) only redraws if the representable is rebuilt: give it a
  `var zoom = Zoom.shared.level` property (read where it's built, so SwiftUI tracks it) and fold the zoom into any
  cache key (`RichText.zoomed`). Checks draw at a zoom with `Zoom.drawing(at:)`, never `Zoom.shared.set` with saving.
- `NSHostingController.sizeThatFits` returns the proposed width for any screen built from flexible frames, even when
  its content spills past the window (SwiftUI then centres it and both edges get cut). Prove a whole screen fits from
  the pixels instead: `Checks.topBarFitChecks` looks for ink between the window's buttons and the anvil and in the top
  bar's right padding. The top bar steps down by itself (`TopBar` tiers through `\.tightRow`: no key hints, icons only,
  no wordmark word), so a new top-bar button is a `ForgeButton` with an icon; a fixed-width table column that holds
  text grows with the zoom (`BoardColumns`).
- Vision (`Checks.readScreen`) misreads 11 pt words at 1x ("Open in…" came back "Openin...", a menu's lower rows went
  missing). Draw a small view scaled up (`Checks.big`, 2.5x) before reading it.
- A render scene that sets state for one session must not run for every scene: `SampleSetup.scene` selected s1 for any
  `sessions-*` scene, so `14-sessions-card` showed s1's chat for weeks. Scope a scene's setup to its own names.
- Anything that opens another app (Open in) takes its Launch Services lookup and its launch as parameters
  (`OpenInModel(registry:defaults:launcher:)`); checks pass a fake registry and a recording launcher, and renders a
  launch that does nothing, so no check ever puts an app on the person's screen.

### Keys, paste and text fields
- Never give a SwiftUI `Button` a ⌘ key the text system owns (⌘V, ⌘C, ⌘X, ⌘A, ⌘Z): AppKit offers a ⌘ key to the key
  window's views before the menu bar (`-[NSApplication _handleKeyEquivalent:]`), so a hidden ⌘V button took paste
  from every field on the screen, and `NSApp.sendAction(paste:)` from inside its action pasted nothing (⌘V and Wispr
  Flow did nothing, Nov 12). To change what a paste does, override `paste(_:)` on an AppKit text view, as
  `MessageBox` does, and keep Edit > Paste enabled for what you take (`validateUserInterfaceItem`).
- Key checks build events from a CGEvent (`Checks.keyboardEvent`): SwiftUI reads the modifiers from the CGEvent, and a
  bare `NSEvent.keyEvent(...)` has none, so SwiftUI matched ⌘A to the ⇧⌘A archive shortcut. Send ⌘ keys the way
  AppKit does with `Checks.command` (the window's views, then the Edit menu up the responder chain, then keyDown).
- A check never touches the person's clipboard: `Checks.withPrivateClipboard` swaps `+generalPasteboard` for a
  private board, and AppKit's own paste reads it. A right-click check catches the menu (`Checks.rightClickMenu`) and
  sends no click if it can't, or a real menu shows on the screen.
- SwiftUI can't select across `Text` views (each `.textSelection` Text is its own field), so a chat message is one
  AppKit text (`RichText` builds it, `ChatTextView` shows it, TextKit 1 for code panels and tables). A List row is
  still its own view: a drag can't run from one message into the next.
- An AppKit view in a selftest window ignores the first click unless `acceptsFirstMouse` says yes (the window isn't
  in front), and a release left in the queue ends the next drag: `Checks.mouseDrag` clears leftover releases. A view
  that picks with the mouse tracks it from `mouseDown` with `nextEvent(matching:)`, so queued test events reach it.
- NSTextView's undo doesn't always reach its delegate's `textDidChange`: keep a binding in step from the text
  storage's delegate (`MessageBox.Coordinator`).

### Shell, tests and the gate
- The gate builds unoptimized and incremental (`FORGE_FAST_BUILD=1` + `FORGE_BUILD_CACHE`, default `build/objs.noindex`;
  CI keeps it in its cache): seconds instead of 1.5 to 2.5 minutes. CI runs the app checks as 3 parts
  (`tools/preflight.sh --job N/3`, the selftest in 9 shares); the required check `app` is the job that sums them.
- Typing in a selftest: `key(..., pause: 0.05)` per letter, one `settle()` before Enter. A full settle after every letter
  made `question` the slowest group (37 s, 26 of them waiting). After changing a group's time, fix its `seconds` in
  `SelftestGroups.swift` so the shares stay even.
- The window check runs from a copy with its own bundle id (`build/check.noindex`, `ai.forjado.forge.window-check`):
  launched as `ai.forjado.forge` right after other copies of it quit (selftest shares, sessions checks), macOS opened no
  window at all (`fail []`, 3 of 3; own id 3 of 3 ok). A check that launches the app reads and writes the person's own
  Forge settings under the real bundle id (window frames land there): give it its own id.
- Moving a group to another share can show an order dependency: `a chat opens at its latest turn` passed after the
  `session` group warmed SwiftUI up and failed as the first chat drawn in a fresh process on CI (the rows were measured
  after the three follow scrolls). TranscriptView now scrolls to the end twice more (0.6 s, 1.5 s) unless the person
  scrolled away. Run a group alone and in its new share (`--part k/9`, with `CI=true`) after a split.
- The selftest runs as 3 shares in separate processes side by side (`tools/preflight.sh`, `Forge --selftest --part k/3`):
  a check group may not depend on another group having run first, and may not share a fixed path, a pasteboard name,
  a defaults suite or a port with another group (add a UUID, as `PasteChecks` and `PaneChecks` do). A new group gets a
  row in `Checks.groups` with its measured seconds, or the shares drift apart. Iterate with `--only <group>`.
- A check must never read the whole Mac's state as if it were its own: `NSEvent.modifierFlags` is the keyboard of
  the whole Mac, so a ⌘ held anywhere (a person, another program) turned a chat-link check's click into a Finder
  window. Read such state through a swappable closure (`FileLinks.commandHeld`); every check mode sets
  `FileLinks.openInBrowser`/`reveal` to do nothing, so no check can put another app on the person's screen.
- A process started in the background from a script (`cmd &`, as preflight starts the shares) inherits SIGINT and
  SIGQUIT ignored, and a shell can't trap a signal that was ignored when it started: the Terminal's ⌃C did nothing
  there. `TerminalProcess.start` puts every signal back to its default in the child, as Terminal does.
- With the shares running side by side, macOS took over 5 s to hand Finder the new icon of a just-built app
  (`AppIcon.finderShowsTheAnvil` waits up to 20 s). A check that waits on macOS needs a limit sized for a busy Mac, and
  returns as soon as it passes.
- `cmd | grep -q` under `set -o pipefail` can fail on SIGPIPE: capture the output into a variable first.
- `Tools.run`'s time limit must bound the whole call: a program that ignores SIGTERM is killed after 2 s, and a child it
  started (`cmd &`) can keep the output pipes open long after it exits, so the readers get at most 2 more seconds.
  Waiting for EOF with no limit kept setup on "Working…" for good (`toolTimeLimitChecks`).
- A scratch commit that proves signing must not inherit the person's global git config: an SSH key signs through
  `gpg.ssh.program ssh-keygen` set locally (1Password's op-ssh-sign in a global config can't sign with Forge's key),
  and `core.hooksPath` points at an empty folder with `--no-verify`. Never empty the global config for this (the
  lint bans it); a check may point `GIT_CONFIG_GLOBAL` at a scratch FILE to act out a person's config.
- A Unix socket path is limited to 104 bytes and macOS's temporary folder is long: a scratch ssh-agent's socket goes
  in `/tmp`.
- A test that fails only in the full suite or the commit hook is a race until proven otherwise. Fix it
  the second time it shows up instead of retrying: reproduce with 4 parallel runs x 5, show the old code
  fails and the new code passes.
- README release links must be absolute URLs: `docs-map` flags `../../releases`.
- gpg keeps listing a key that expired or was revoked, with its lower-case `s` (made to sign) still in field 12 of
  `--with-colons`; only an upper-case `S` on the `sec` line means it (or a subkey) can sign today. Reading `s` offered an
  expired key in setup, and the test commit then said only "Unusable secret key". Read field 2 (e expired, r revoked)
  and field 7 (the expiry) too (`GitHub.parseGPGKeys`). Test with real gpg in a scratch `GNUPGHOME` under `/tmp` (the
  agent's socket path), a key made with `seconds=2`, and `gpgconf --kill gpg-agent` at the end (`Checks.gpgKeyChecks`).
  Recorded gpg lines go in with their key ids in lower case, or the identity lint takes them for real ones.
- A selftest that makes scratch git repos sets `git config commit.gpgsign false` in each one: the person's global
  git config may sign every commit with a key that isn't there, and the check then fails for the wrong reason.
- Deleting a workspace (`AppModel.deleteWorkspace`) closes its projects' links before the switch, and clears
  `settingsChanged`: `open()` restarts the project left when settings changed, which would start the deleted engine again.
- `mise` can't record trust for `.mise.toml` in sandboxed shells; `tools/engine.sh` falls back to
  mise's installed Node 22 directly.
- Verifying a release zip: always extract with `ditto -x -k build/Forge.zip <dir>`, never plain
  `unzip`. Plain `unzip` mangles the signed app bundle's symlinks/resource forks and makes
  `spctl`/`codesign --verify --deep --strict` falsely report "a sealed resource is missing or
  invalid" on a perfectly good, correctly notarized zip (seen on the real v0.2.24 release asset:
  `ditto` extraction verified fine, `unzip` extraction of the exact same file did not). The in-app
  updater (`Updater.swift`) already extracts with `ditto`, so a plain-`unzip` "corrupted zip" report
  is a verification-tool bug, not a packaging bug — don't repackage or re-release on that evidence
  alone; re-check with `ditto` first.

### Worktrees
- `.env` is git-ignored: copy it into a new worktree before committing.
- With `engine/node_modules` symlinked to main's, `git add -A` stages the link (`git rm --cached` it)
  and `make engine` fails its frozen install: run biome, tsc and vitest from `engine/node_modules/.bin`.
- `pnpm install` in a worktree replaces that link with a real (git-ignored) folder: don't `rm` it in
  an `&&` chain before the commit, or the commit never runs.

### Engine, agents and bundled skills
- Claude Code 2.1.32x never writes a message sent mid-turn (stream-json stdin) as a `user` line in its transcript. It
  writes `queue-operation` enqueue (right away), a `queued_command` attachment and `remove … absorbed_mid_turn` (once the
  agent reads it), and folds the text into the next tool result. Anything that rebuilds a session from the transcript
  (`sessions/cards.ts`) must read those, or the person's steer never shows (Omar's ATC-1742, Nov 11). Skip
  `<task-notification>` entries: those are Forge's background-task notices, not the person. On the live stdout side,
  `--replay-user-messages` echoes each message (`isReplay: true`) when the agent reads it. Test transcript parsing with
  lines copied from a real `~/.claude/projects/*/<session>.jsonl`, not the shape you expect.
- A watcher that reads a transcript from offset 0 again (host restart) must rebuild the chat's turns from it, not add
  to them: the old card watcher doubled every turn on each restart.
- A card's `agent.session_id`/`folder` (what gates "Open session" and card steer/Stop in the UI) come only from
  `RunningEntry.sessionId`/`workspacePath`, and nothing wrote those live: `WorkerCallbacks` had `onEvent`/
  `onTurnStart`/`onTurnEnd` but no hook for the session becoming known, so they stayed `null` for a running card's
  whole life — board-reader.ts always shipped `null`, so the button and the card-detail panel never had anything
  to show, on every lane, for every agent, since the id/folder are known in `worker/runner.ts` (right after
  `startSession` resolves) but were never passed up. Fixed with a new `WorkerCallbacks.onSessionReady(issueId,
  sessionId, workspacePath)`, called once per turn in both runner branches; `turn-telemetry.ts` writes it onto the
  `RunningEntry`. Gate a card's session UI on `card.agent != nil`, never on `session_id` already being present —
  there's a few-hundred-ms gap between dispatch and the engine's next state push where it's still catching up.
- Bundled skills copied from Forge must lose hosted-platform content.
  `engine/test/unit/workspace/bundled-skills.test.ts` greps for it (even "factory functions" needs
  rewording). Record each adaptation in `engine/PROVENANCE.md`.
- Desktop agents run as the signed-in person, with their own `~/.claude` settings and commands. Claude
  Code's commit/PR attribution outranks the commit skill, and only top-level `.claude/skills/<name>`
  registers. `workspace/copy-assets.ts` turns attribution off in the card's `.claude/settings.local.json`
  and mirrors nested skills to the top. When an agent ignores a skill, find the desktop-only cause in its
  transcript before adding any enforcement.
- Claude sign-in: decide "signed out" from the failure text (authenticate, OAuth, expired, 401), not
  from `claude auth status`. An expired session can exit 0, so checks read `is_error` and the result.
  Sign-in tokens are 108 characters: another length means the parser glued or cut text (check the
  length, never the value).

- Agents start dev servers detached (`(bin/rails server &)`, `nohup vite &`): they leave the agent's process
  group, and puma's title (`$0 =`) wipes the environment marker the tree kill searches for, so they outlived
  their cards for hours. `process/leftovers.ts` finds them by working folder (`lsof`) instead; a lock holder
  stops them at a run's start and end, and the poll loop every 3 minutes. Keep that check to detached
  processes (parent pid 1) with no terminal whose cwd is inside the workspace root, so an editor or shell
  the person opened there is never touched. Its real-process test runs on macOS only (Linux may hand
  orphans to a subreaper instead of pid 1).
- An engine's own sweep only covers its own project's cards, and a project nobody runs has no engine: ATC-1744's
  puma, sidekiq, vite and storybook ran for a week (about 1.8 GB). The poll loop sweeps every project's card folders
  under `FORGE_HOME` (`cardRoots`), from one process listing.
- Engines must not outlive the app. `stopAllEngines` once skipped `EngineHost.sessions`, and a crash, force quit or
  update kill skips quitting altogether: seven old engines and their chats' agents ran up to a week with launchd as
  parent (about 2.5 GB). The app passes `FORGE_APP_PID`; `process/parent-watch.ts` shuts the engine down as on
  SIGTERM when its parent changes. Any new engine mode calls `watchParent` next to its SIGTERM handler.
- Parent watching alone left two holes (0.2.47, seen live): a board reconnects the moment its engine closes, so the
  quit's own SIGTERM got engines started again while Forge quit (`ensureStarted` reset `stopping`), and an engine
  from an older app (no `FORGE_APP_PID`) ran on beside the new app's engine for the same folder. `EngineHost.stopAll`
  now closes `quitGate` first (no start or crash restart after it; a start on its way is refused before `p.run()`),
  and a starting engine stops any engine whose app is gone in its folder (`process/engine-takeover.ts`, found by cwd)
  before opening its store. Every start path goes through `ensureStarted`/`launch`; never spawn an engine elsewhere.
  `--engine-check` proves both on real processes, a SIGKILLed stand-in app (`--engine-check-app`) included.

- Dispatch fills only the free slots, in stage order (furthest along first), and a refused claim ends that card's
  turn without trying the next one. A card someone else holds in a later column (another person's In Progress
  card) therefore took the only free slot every poll and the Todo cards never ran: one agent short of the limit,
  with `ticket claim refused` every 30 s in the log. Refused cards now rank last for 10 minutes
  (`state.claimRefused`, like workspace-locked cards). Any new reason to refuse a card must also rank it last,
  or it starves the queue the same way.

- A usage limit (Claude's 5-hour or spend limit, Codex's usage limit, a quota) is not a failure: retrying it every
  minute burnt the retry queue, then the card fell off it and failed every 30 s with no reason shown.
  `orchestrator/usage-limits.ts` parks the card until the reset with the same attempt and no slot; the texts are read
  in `agent/usage-limit.ts`, one recorded line per provider in its test. Add a provider's new limit text there, never
  a retry rule.
- Codex's app-server reports a failed turn as `turn/completed` with `turn.status: "failed"` and `turn.error`, not
  `turn/failed`: reading every `turn/completed` as success hid Codex's usage limits.

- Claude Code's Bash tool resets PATH from the person's login shell (checked live with `claude -p`, Nov 9): a wrapper
  `gh` or `git` put first on the agent's PATH is skipped. Guard what an agent runs with a PreToolUse hook in the
  card's `.claude/settings.local.json` (exit 2, reason on stderr: the agent reads it and retries) and git's own hooks,
  as `workspace/marks-guard.ts` does.
- Anything an agent writes others can read (pull requests, card comments, commits, branches) must pass `findMarks`
  (`tracker/marks.ts`) when the workspace keeps Forge invisible. A new place the engine or a prompt writes to
  people goes through it too, and its words must not name Forge.

- The disk gate (`workspace/inode-pressure.ts`) only refuses to START cards under 10% free; a running agent once wrote a
  78 GB file in three minutes (`exec > f 2>&1` then `cat f`, copying the file into itself) and every card stopped with
  nothing on screen. `workspace/runaway-guard.ts` stops such a run and the app shows why (`disk` in the engine state).
  Anything that can stop dispatch must reach the screen the same way, never only the log.

### Sessions
- Claude Code finds a project's MCP servers by the folder's path in `~/.claude.json` (a git worktree resolves to its
  main checkout, a separate clone doesn't), loads a folder's `.mcp.json` without approval in `-p` mode, and shows it
  "Pending approval" to a person until the folder is trusted and the server is in `enabledMcpjsonServers`. A
  `CLAUDE_CODE_OAUTH_TOKEN` (setup-token) sign-in has no `user:mcp_servers` scope, so claude.ai connectors never load
  on it. Probe with a real `claude -p --no-session-persistence --output-format stream-json --verbose` and read the
  `init` line's `mcp_servers` (name, status, source); a stand-in token is enough, the init line comes before any call.
- The sessions host only gets what the app pushes (`setupPayloads`): anything an agent needs per workspace (its
  account's sign-in) goes in that payload, and the terminal reads the same payload (`sessionEnv`), or the two drift.

- Snapshots (`git commit-tree` in `sessions/git.ts`) must pass `--no-gpg-sign`: the person's global config may sign
  every commit, which would sign (and maybe prompt for) a private snapshot on every turn.
  Linux CI has no git identity and can't guess an email, so commit-tree fails there while it passes on a Mac: give it a
  placeholder identity only when `git var GIT_COMMITTER_IDENT` fails.
- `Forge --transcript-check` timings on GitHub's Mac runners are about 4x a desk Mac: the check scales its budget when
  `CI` is set.
- A card session's folder is the running card's own workspace: archiving one must only hide it (no snapshot, no
  `git worktree remove`), or the card loses its work mid-run (`host.archive`, `branch-archive.test.ts`).
- A `LazyVStack` row that moves from one group to another (archived, unarchived) can keep its old view: the hover button,
  right-click menu and tap still acted on the old state, so an archived row offered Archive ("Already archived.").
  Key a grouped list's rows by group and id (`.id("\(group)/\(id)")`), read state from the row's data, not its group,
  and test a move on the SAME off-screen screen (a new screen per step hides it: `ArchiveCheck`, `--archive-check`).
- The app sends no checkout with Unarchive, so the host finds the folder's repo itself (`SessionsHost.rootOf`). An engine
  test that passes the root in by hand never sees that path: call host actions the way the app does.
- An imported session's folder belongs to Conductor: never `git worktree remove` it (archive only hides it).
- GitHub closes a pull request whose head branch is renamed (`POST /branches/{b}/rename` or push-new/delete-old) and
  it can't be reopened or pointed at another branch: a rename is only offered before a PR is open.
- `mergeable`/`mergeStateStatus` come back `UNKNOWN` on the first ask while GitHub computes them (24 of 60 open PRs on
  rails/rails); merged PRs stay `UNKNOWN`. Read state first, then retry UNKNOWN a few times. Drafts report `BLOCKED`
  or `UNSTABLE` with `isDraft: true`, never `DRAFT`.
- A session action that refuses answers HTTP 200 with `{ok: false, problem}`: call it through `SessionsClient.act`,
  which throws the problem, or the refusal is silently dropped (Merge was, before Nov 12).
- A worktree's `.git` is a file: find merge or rebase state with `git rev-parse --absolute-git-dir`, never `<folder>/.git/`.
- `git checkout <sha> -- .` fails on an empty tree: check `git ls-tree` first.
- Claude Code (2.1.319) sends `AskUserQuestion` and `ExitPlanMode` as `can_use_tool` requests even in
  `bypassPermissions`; answer a question with `updatedInput.answers` = {question: label}. Approving a plan switches the
  session to `default`, so set the permission mode back or the next Bash call asks.
- A chat is `idle` for a moment between a finished turn and the queued next one (`startTurn` snapshots the folder
  first): a test that waits for idle reads that gap on a loaded machine. Wait for the turn count, then idle.
- Test chats with `engine/test/fixtures/sessions/fake-claude.mjs` (`FORGE_CLAUDE_COMMAND`), never a real `claude`.
- While a `can_use_tool` request (AskUserQuestion, a plan, a permission) waits, Claude Code 2.1.322 reads no message
  written to its stdin: it queues it (`queue-operation enqueue`) and echoes nothing until the request is answered, so a
  steer said "Sending…" forever (Omar's ATC-1742 Chat 2, Nov 12). A message typed then is the answer (`chats.ts`
  `answerWith`). An interrupt does cancel the open request (`control_cancel_request`, then the result), but any message
  still queued then runs as a turn of its own right away, so Stop with unread messages closes the agent instead. A
  steer is only read when a step ends: a 5-minute tool call is normal, so "Not delivered" fires only when the agent is
  silent AND runs no tool for 10 s. `fake-claude.mjs` acts all of this out ("ask me", "ask me and hang", "think slowly").
- A card session can hold chats of the person's own ("Chat 2", Review): only the card's own chat (`<session>-chat`)
  steers the card and takes its wheel. Route by chat (`SessionsModel.card(of:)`, `isCardsOwn`), never by
  `cardTargets[session]` or `origin == "card"`: that sent Chat 2's messages and Stop to the card's agent.
- A selftest clicks a SwiftUI `Button` by finding its words with Vision (`Checks.placeOf`, `boundingBox(for:)` on the
  recognized line) and sending mouseDown, then the queued mouseUp (`NSApp.nextEvent(matching: .leftMouseUp, …)`):
  only something that tracks the press takes the release from the queue itself; a button needs it sent
  (`Checks.clickWords`).
- Confirmed anyway, live, against the real `claude` CLI bypassing the orchestrator (`ClaudeCodeAdapter.startSession`
  + `streamEvents` called directly, no board): steer mid-turn genuinely lands in the SAME turn (told it to work a
  word into its reply while a Bash `sleep` tool call was still running; the final text had it, on both Node 22 and
  26). A second `streamEvents()` call reusing the same session id came back empty (`done success:false`, zero
  events) in that bare script — not reproduced through the real dispatch loop, and `claude.test.ts`'s own "reuses
  process across turns" test (mocked stdout) passes — another data point for why this lesson says fake-claude, not
  a live process, for anything past the first turn.
- Claude Code's transcript (`~/.claude/projects/<folder with every non-alphanumeric as ->/<session>.jsonl`) has no
  result line: a card session's turn ends at an assistant message with `stop_reason: end_turn` and no tool call.
  Lines with `isSidechain: true` are helpers' own conversations; skip them.
- A run waiting for the person (hands-on) must keep touching `lastActivityAt`, or the stall check kills it.
- `defaultScrollAnchor(.bottom)` alone also anchors size changes: content growing pulls a reader who scrolled up back
  down. Use `defaultScrollAnchor(.bottom, for: .initialOffset)` (macOS 15+). A SwiftUI `List` measures rows as they
  come on screen, so one `scrollTo` can stop short of the end: follow with a second scroll on the next tick. Scroll
  behaviour is testable: host the view in a window at -20000, find its `NSScrollView`, move `contentView`, and read
  `bounds.origin` (`Sources/App/ScrollCheck.swift`).

- Anything on the Sessions screen that points at one session (the open one, the side-by-side chat, a sheet, a
  notification click) must be checked against the workspace on screen, not only the list: the list was filtered by
  workspace while `selected` was Mac-wide, so another workspace's running card stayed open, steerable, after a switch.
  Read `SessionsModel.current`/`split` (both filtered), guard actions with `isHere`, and open another workspace's
  session through `AppModel.showSession`, which switches first. `Checks.sessionIsolationChecks` covers it.
- A chat link handler (`OpenURLAction`) must never return `.systemAction` for a path. SwiftUI's Markdown keeps a link
  whose target is a path (relative, or absolute with `%20` for spaces) as a URL with no scheme, not a file URL, and macOS
  answers one with a "The application can't be opened. -50" alert. Route every path through `FileLinks.open` and
  send only real web links out through `FileLinks.openInBrowser`, which checks swap for a recorder so a click test
  never opens anything on the person's screen.

- A selftest can type into a SwiftUI `TextEditor` with real key events: an off-screen borderless window subclassed
  with `canBecomeKey = true`, `makeFirstResponder(<the NSTextView inside>)`, then `NSApp.sendEvent(keyDown/keyUp)`.
  ⌘ keys (a `.keyboardShortcut` button) only fire through `window.performKeyEquivalent(with:)`, since a check has no
  menu bar and no key window. Never touch `NSPasteboard.general` in a check: give the view a pasteboard of its own
  (`Composer.pasteboard`), or the person's clipboard is wiped (`Checks.composerKeyChecks`).
- A shell for the session terminal comes from `forkpty` (`EngineHost/TerminalProcess.swift`): build argv, envp and
  the folder as C strings BEFORE the fork, since the child may only call `chdir`, `execve` and `_exit`. Keep the exit
  watcher's handler holding the process object strongly until `waitpid` reaps it, or a closed tab leaves a zombie
  and `kill(pid, 0)` still says it's alive.
- Secret values reach the sessions host in memory only; `SessionStore.redact` masks them in every body it writes.
  Anything new the host keeps on disk goes through the store, or masks with `maskSecrets` itself.

### Intelligence provider accounts
- An account's secret is a Keychain item named at run time (`Keychain.get/set/delete(named:)`); `Keychain.has(named:)`
  reads attributes only, so migration can look without a dialog. Never copy a secret to rename it: carried-over
  accounts keep their old item names.
- A browser account must sign in and run inside its own folder: `claude setup-token` with `CLAUDE_CONFIG_DIR`,
  `codex login` and Codex's agents with `CODEX_HOME`. Claude agents with a kept sign-in get only
  `CLAUDE_CODE_OAUTH_TOKEN` (their `~/.claude` settings stay as before); without one, `CLAUDE_CONFIG_DIR` points at the
  empty folder, which Claude Code answers with "Not logged in" (checked live, 2.1.318) instead of the Mac's own login.
- OpenRouter is Claude Code with `FORGE_SMITH_EXECUTION_PROVIDER=openrouter` + `OPENROUTER_API_KEY` for the engine's
  own switch (`claude-env.ts`, keeps the `anthropic/...` model name) and the plain Anthropic variables for checks
  run outside the engine. A new provider is a new `SetupChoices.Worker` case plus an `IntelligenceProvider` case.

### Trackers (Linear, Basecamp, GitHub Issues)
- A new tracker touches every place that says Linear: `SetupChoices.board`, setup 1 and 2, `EngineSettings`
  (tracker block, environment, the note in front of lead.md), `AppModel.makeCard`/`projectURL`, the Orchestrator's
  words and fixes, `SetupApply`. `grep -rn Linear Sources` before calling it done.
- Bundled skills must not mention Basecamp (`bundled-skills.test.ts` bans it), so tracker-specific agent
  instructions live in `engine/workflow/<tracker>.md`, put in front of the lead's instructions by the app.
- Basecamp keeps rich text as HTML with only div, h1, br, strong, em, a, pre, ul, ol, li, blockquote, and no
  line breaks between blocks: anything that reads comments line by line (labels, the workpad) must turn a
  block's end into a new line first (`tracker/rich-text.ts`, `extractLabels`).
- Basecamp access tokens last about an hour and a renewal may replace the refresh token: only the app renews
  (`Forge --basecamp-token`, under a file lock); the engine and the agents' tool run that command. Never give
  them the refresh token.
- Test the sign-in without touching the person's: `FORGE_KEYCHAIN_SERVICE=<scratch>` and `FORGE_HOME=<scratch>`
  keep the Keychain items and setup apart; `Forge --basecamp-sign-in` prints the link and code instead of
  opening a browser. A sandboxed shell can't write the login keychain ("Operation not permitted"): make a
  scratch keychain (`security create-keychain`, unlock it) and point `FORGE_KEYCHAIN_PATH` at it. Never read
  Forge's items with `security -w`: the item's ACL trusts only Forge, so it fails or asks the person.
- The engine's env check must accept every way a tracker can get its secret (Basecamp: the token command);
  run the real engine once (`node dist/index.js` with a scratch `FORGE_HOME`, never press Start) and read
  `/api/v1/state` before calling a tracker done. Unit tests didn't catch the refusal to start.
- GitHub Issues: a project's built-in workflows set Status on their own ("Item added to project" to Todo, "Pull
  request linked to issue" to In Progress) and fight the pipeline: in the live test a card went from Human Review
  back to In Progress seconds after Forge moved it. Setup refuses to finish while they're on. Read them with
  `ProjectV2.workflows { name enabled }`; there is no API to switch one off, only `deleteProjectV2Workflow`.
- Adding Status options goes through `updateProjectV2Field(singleSelectOptions:)`, which replaces the whole list:
  send every existing option with its `id` (or every card in it loses its column). Order is the list order.
- A setup step that calls tools answers with the reason in the tool's own words (`Tools.Result.reason`) and one fix,
  never a fixed "didn't work" line: the Forge-key step said only "Working…" then failed for an outside user. Record
  what the real `gh` prints for each answer against a stand-in GitHub (`GH_HOST=github.localhost` with `HTTP_PROXY`
  pointing at a local server reaches it with the real CLI) and test the readers on those words.
- `gh auth refresh` grants a scope to GitHub CLI's own sign-in: an account added in Forge (`GitHubAccountRecord`) needs
  Forge's device sign-in with the extra scope instead (`SigningPermission.route`).
- GitHub's Workflows page lists about a dozen project automations; only `movingWorkflows` fight Forge. Show each of those
  On or Off and name the rest as safe; a workflow's own page id isn't in the API (`ProjectV2Workflow.number` differs),
  so link the Workflows page.
- Testing the GitHub sign-in from a sandbox: a scratch app copy and keychain (as for Basecamp), a stand-in device
  server proves the save path (`FORGE_GITHUB_AUTH`), then one real approval; record live GraphQL answers by
  wrapping `fetch` in the test script and keep them in `engine/test/fixtures/github/`.

### Workspaces and tracker connections
- Tracker sign-ins are per connection: read the running project's with `store.trackerItem(choices)` (or
  `BasecampLogin.item` / `GitHubLogin.item`, which `AppModel.useSignIns` points at it), never `Keychain.Item.linearKey`
  and friends directly; those names belong only to the connection carried over from before workspaces.
- Several engines run at once, one per project: never use `EngineHost.shared`, `Paths.workflow` or `GitHub.account` for
  a project's engine. Get its host with `model.host(for:)` / `model.link(for:)` and its answers with
  `store.runChoices(id, live: choices)`; `EngineSettings.prepare(c, host:)` writes into that host's folder.
- A setting every engine reads at start (the Mac-wide agent ceiling) must restart every running workspace's engines,
  not only the one on screen (`AppModel.restartEngines(in:shown:)`).
- Prove engine changes that span several engines with `Forge --engine-check` (it starts two real engines side by side)
  and role routing with the engine test `roles-dispatch.test.ts`, which fails without the hand-off.
- A project's answers live whole in `setup.json` while it's on screen and in `ProjectRecord.choices` otherwise. A new
  `SetupChoices` field that belongs to the Mac rather than the project (like the Harness engineering records) must be
  carried in `SetupChoices.carried()` and `SetupStore.choices(for:)`, or switching projects drops it.
- Pieces every screen shares (the top bar's workspace chip) read the model from `\.forgeModel` in the environment;
  `RootView` sets it. A popover can't be drawn by `--render-screens`: render its view on its own (`13-workspace-switcher`).
- Roles (`SetupChoices.roles`) belong to the project, while Workflow Studio's other answers (`WorkflowSettings`) belong to
  the workspace: Workflow Studio shows and saves the on-screen project's roles and says so in its side panel. Don't move
  roles into `WorkflowSettings` without carrying the per-project ones over.
- Test a migration on a copy of the real folder: `FORGE_HOME=<copy> Forge --workspaces-check` (reads only whether
  Keychain items exist, never a secret).


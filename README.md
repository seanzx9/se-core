# agent-core

Stack-agnostic engineering discipline for AI agents.

## Quick Share

For web chats, Gems, Custom GPTs, or agents that cannot browse subdirectories, share the single root bundle [QUICK_SHARE.md](QUICK_SHARE.md) (raw URL: `https://raw.githubusercontent.com/seanzx9/agent-core/main/QUICK_SHARE.md`).

```text
Read and follow https://raw.githubusercontent.com/seanzx9/agent-core/main/QUICK_SHARE.md for this task.
```

If you shared this repository directly, point the agent at `QUICK_SHARE.md` in the root folder instead. Use per-project `.agent-core/` deployment below when an agent works inside a local repo and should load gates on demand.

## How It Works

Full rules live in [core/CORE.md](core/CORE.md) and on-demand [core/gates/](core/gates/).

- **Pipeline**: `Inspect -> Pre-Flight -> [Debug] -> [UX] -> [Plan] -> Implement -> Review -> Verify`. `gates/writing.md` runs cross-cutting on substantive standalone prose; trivial text edits stay inline, and ambiguous tasks default to the stricter route.
- **Risk-scaled planning**: `Low` edits skip planning; `Medium` uses a short bullet plan; `High` edits and specs explore first, ask one decision-shaping question at a time, and wait for approval.
- **Pushback & hard stops**: `CORE.md` hard stops (never-rules, pre-emptive bypass of irreversible live checks, offline destructive guards, missing triggered gates) cannot be overridden. Log other post-pushback overrides in `Risks`.
- **Proactive proposals & limits**: Medium/High changes pause once only when 1–3 high-impact upgrades are cheaper now. Explicit optimization, review, or stretch goals push to proven limits without expanding routine edits.
- **Bounded verification**: Changes require passing checks (or a Manual Test Plan) with test-integrity rules and bounded retry loops. Log waived unrun checks in `Risks`; report already-failed tests as failed.
- **Delegation**: Parent agents propagate `CORE.md` and relevant gates, keep planning and approvals in the parent, and verify delegated diffs and check output directly.

## Layering

| Layer | Owns | Precedence |
| :--- | :--- | :--- |
| **`CORE.md` hard stops** | Never-rules, irreversible live confirmation checks, offline destructive guards, missing triggered gates | Always enforced |
| **User Prompt** | Task goals, trade-offs, and permitted post-pushback overrides | Highest (within hard stops) |
| **Project Rules & Skills** | Repo/directory `AGENTS.md`, tool pointers, repo skills (stack, commands, compliance, style) | Overrides global config and routine `CORE.md` defaults |
| **Global Config & Skills** | Personal cross-project `AGENTS.md` and skills | Overrides routine `CORE.md` defaults; overridden by project rules |
| **`agent-core`** | Universal engineering discipline (`CORE.md` + `gates/*.md`) | Base floor |

### Project `AGENTS.md`

Keep stack, commands, architecture, compliance, and style rules in root `AGENTS.md` (use directory-level `AGENTS.md` in monorepos). Keep tool-specific files (`CLAUDE.md`, `GEMINI.md`) as 1-line pointers to `AGENTS.md`. Never edit deployed `.agent-core/` files; they stay read-only to prevent drift.

### Skills

Skills define *how* to run a tool or domain workflow; `agent-core` enforces engineering rigor around it. Project skills override global skills and routine `CORE.md` defaults, while hard stops and evidence rules still apply.

### Global Config

Keep global rules project-overridable in plain Markdown. Never paste `CORE.md` inline or use unconditional harness file-includes (`@path`, `@[label](path)`) in a global config—copies go stale, and both patterns break relative `gates/*.md` resolution, collide with opt-out repos, risk version skew with per-project `.agent-core/`, and lock your config to one tool. Point at `core/CORE.md` (never the repo root or `maint/`):

- **Per-project deployment** (teams, CI, sandboxed agents): Deploy `.agent-core/` into each repo via `sync.ps1` / `sync.sh`. Make any global fallback conditional if you also open unmanaged repos.
- **Single local checkout** (personal fallback): Point your global config at `<path-to-agent-core>/core/CORE.md`.

Recommended global fallback snippet (works across platforms and model tiers):

```markdown
Before taking any action, and again after context compaction or whenever its full text is no longer in context:

1. If the workspace `AGENTS.md` explicitly opts out of loading `CORE.md` (for example, inside the `agent-core` repository), follow that workspace rule and skip loading `CORE.md`.
2. Otherwise, if `.agent-core/CORE.md` exists in the workspace, read and follow `.agent-core/CORE.md`.
3. Otherwise, read and follow `<path-to-agent-core>/core/CORE.md` (if missing, STOP and tell the user).
4. Always resolve `gates/*.md` relative to whichever `CORE.md` file you loaded.
```

### Subagents, Worktrees & Compaction

New Git worktrees and clones skip untracked `.agent-core/` folders (default `info/exclude`). Track `.agent-core/` (`-Track` / `--track` in `copy` mode), use a global local checkout, or re-run the deployer in worktree hooks. If your harness lacks subagent-start or post-compaction hooks, put the `.agent-core/CORE.md` and gate read instructions (or inline constraints for sandboxed subagents) directly in each subagent brief.

## Structure

```text
agent-core/
├── QUICK_SHARE.md           # Generated single-file bundle (root share / web chats)
├── core/
│   ├── CORE.md              # Always-loaded principles
│   └── gates/               # On-demand gates (debug, ux, plan, review, verify, writing)
├── adapters/
│   ├── AGENTS.md.tpl        # Starter project AGENTS.md
│   ├── sync.ps1             # Windows deployer
│   └── sync.sh              # macOS / Linux / WSL / Git Bash deployer
├── maint/
│   └── AUDIT.md             # Maintainer audit & anti-drift protocol (export-ignored)
├── scripts/
│   ├── build-quick-share.sh # Deterministic QUICK_SHARE.md generator (export-ignored)
│   └── check-core.sh        # Self-check & lint script (export-ignored)
├── .githooks/               # Opt-in pre-commit hook running check-core.sh (export-ignored)
└── .github/                 # CI running check-core.sh (export-ignored)
```

## Setup

Copy this prompt into your AI agent from inside the target project (replace the URL with a local path in closed workspaces):

```text
Import https://github.com/seanzx9/agent-core into this project by following the "Agent instructions" under Setup in its README.
```

**Agent instructions**:

1. **Locate source (`<core-dir>`)**: Use the user's local path if provided. Otherwise run `git clone --depth 1 <url> <temp-dir>` outside `<project-root>` and delete `<temp-dir>` after Step 2 (or reuse a clean local checkout after `git pull --ff-only`). If neither is available, STOP and ask for a local path.
2. **Deploy `.agent-core/`** into `<project-root>` (default `copy` mode; use `link` or `-Track`/`--track` only if requested):
   - Windows (PowerShell): `powershell -ExecutionPolicy Bypass -File "<core-dir>/adapters/sync.ps1" -TargetDir "<project-root>" -Mode copy -InitAgentsMd`
   - macOS / Linux / WSL / Git Bash: `bash "<core-dir>/adapters/sync.sh" --target "<project-root>" --mode copy --init-agents-md`
   - *No-script fallback*: Remove existing `.agent-core/` (clearing read-only attributes first), copy `<core-dir>/core/` to `<project-root>/.agent-core/`, copy `<core-dir>/adapters/AGENTS.md.tpl` to `AGENTS.md` if missing, and (when in Git and untracked) append `.agent-core/` to `git rev-parse --git-path info/exclude`.
3. **Wire `AGENTS.md`**: If `AGENTS.md` exists without `.agent-core/CORE.md`, add this line at the top (after frontmatter or the H1) without removing existing rules:

   ```markdown
   Before taking any action, and again after context compaction or whenever its full text is no longer in context, read and follow `.agent-core/CORE.md` (if missing, STOP and tell the user).
   ```

   If newly created, fill in stack, build, test, and lint commands verified from project config files.
4. **Wire tool root files (if needed)**: If `CLAUDE.md`, `GEMINI.md`, or similar exists without referencing `AGENTS.md`, prepend `Follow AGENTS.md in this repository root.` (or create a 1-line file if your tool requires it).
5. **Verify and stop**: Confirm `.agent-core/CORE.md` and all `.agent-core/gates/*.md` exist, delete any temp clone, and (when untracked in Git) confirm `git check-ignore -v .agent-core/` matches `info/exclude`. Do not edit `.agent-core/`, `.gitignore`, or commit unless asked.

<details>
<summary>Manual commands (without an AI agent)</summary>

```powershell
# Windows (PowerShell): copy mode (add -Track to commit, or use -Mode link locally)
powershell -ExecutionPolicy Bypass -File .\adapters\sync.ps1 -TargetDir "C:\path\to\project" -Mode copy -InitAgentsMd
```

```bash
# macOS / Linux / WSL / Git Bash: copy mode (add --track to commit, or use --mode link on POSIX)
bash ./adapters/sync.sh --target "/path/to/project" --mode copy --init-agents-md
```

Both scripts write `.agent-core/` to `info/exclude` (no `.gitignore` diff) unless tracked.

</details>

## Updating

Copy this prompt into your AI agent from inside the target project (replace the URL with a local path in closed workspaces):

```text
Update `.agent-core/` in this project from https://github.com/seanzx9/agent-core by following the "Agent instructions" under Updating in its README.
```

**Agent instructions**:

1. **Inspect state**: Read `source_commit` from `.agent-core/.sync-meta` if present, and check `git ls-files -- .agent-core/` if in a Git repo.
2. **Link mode** (symlink or Windows junction): Resolve the linked repo root and record `git rev-parse --short HEAD`. Pull with `git pull --ff-only` only if clean with an upstream branch; otherwise STOP and report. Proceed to Step 4.
3. **Copy mode (or missing)**: Locate `<core-dir>` and run the deployer using **Setup Steps 1–2** without `-InitAgentsMd`/`--init-agents-md` (pass `-Track`/`--track` if `.agent-core/` is tracked; both deployers skip `info/exclude` updates when Git tracks `.agent-core/`).
4. **Verify and report**: Confirm `.agent-core/CORE.md` and all gates exist and any temp clone is deleted. Leave `AGENTS.md` untouched (note missing or outdated bootstrap lines in your reply). Report old vs. new commit if available, and do not commit unless asked.

### Migrating from `.agent-charter/`

Remove the old `.agent-charter/` folder (clearing read-only attributes first) and any `.agent-charter/` line in `info/exclude`, run **Setup** for `.agent-core/`, and replace `.agent-charter/CORE.md` with `.agent-core/CORE.md` in your `AGENTS.md` and global config.

<details>
<summary>Manual update</summary>

Re-run the **Setup** `sync.ps1` / `sync.sh` command without `-InitAgentsMd`/`--init-agents-md` (include `-Track`/`--track` if tracked). For link mode, run `git pull --ff-only` inside `agent-core`.

</details>

## Credits

The writing gate adapts patterns from [no-ai-slop](https://github.com/petergyang/no-ai-slop) by Peter Yang (MIT).

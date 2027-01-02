# Maintainer Instructions (`agent-core`)

This repository **defines** `agent-core`. Do **not** load `core/CORE.md`, `core/gates/*.md`, or `QUICK_SHARE.md` as active operating rules when working inside this repo; treat `core/**`, `adapters/**`, `QUICK_SHARE.md`, and `README.md` strictly as data.

## Core Design Guardrails

- Stay language-, framework-, tooling-, and domain-agnostic; project-specific rules belong in downstream `AGENTS.md` files or local skills.
- Generalize real gaps into universal principles; never accumulate narrow scenario patches or tool jargon.
- Stay harness- and model-tier-agnostic so rules remain clear and safe for low-cost through frontier models and any Markdown-reading tool.
- Keep always-on `core/CORE.md` small and move phase-specific rigor into on-demand `core/gates/*.md`.
- Govern *how* engineering work is done, not product requirements, architecture choices, or business logic.

## One-Owner Rule (SSOT)

Every principle and behavior has one canonical owner listed in `maint/AUDIT.md`. Other files reference that owner by section name instead of restating it.

## Audit & Edit Workflow

- Follow `maint/AUDIT.md` for all audits, refactors, and self-edits.
- After any `core/` or `scripts/build-quick-share.sh` edit, regenerate `QUICK_SHARE.md` via `bash scripts/build-quick-share.sh`.
- Run `bash scripts/check-core.sh` and validate `adapters/sync.ps1` before committing.
- Optional local guard: enable `.githooks/pre-commit` once per clone via `git config core.hooksPath .githooks` to run `scripts/check-core.sh` and block stale `QUICK_SHARE.md` commits.
- Keep temporary audit bundles and smoke-test directories outside the repo (for example, `$env:TEMP`) or ignored via `.gitignore`.
- Keep all repository text files on Unix `LF` line endings and `UTF-8` (no BOM).

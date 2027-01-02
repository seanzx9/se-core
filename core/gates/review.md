# Review Gate

- **Trigger**: Mandatory after any edit or live action (and pre-action for destructive/live commands), or for read-only reviews and audits. Docs/trivial edits use the inline checklist in `CORE.md` `Docs / trivial edits`.
- **Blocked until**: Inspect the actual full diff of modified files (or exact command/payload before a live action), available callers/dependents, and project/domain rules directly; never review from memory. Report missing external context as blind spots.

## Mindset

- Treat changes as guilty until proven safe; hunt for failures under bad input, concurrency, scale, retries, or abuse. Never rubber-stamp or pad with praise.
- Sweep the entire declared scope across applicable checklist items rather than stopping after the first few findings (if a codebase is too large for one pass, propose partitioning scope upfront and list uninspected areas as blind spots).

## Checklist

- **Project rules**: Strict compliance with applicable project and domain rules.
- **Root fix**: Solves at the source with zero bandaid workarounds (no arbitrary sleeps masking races, swallowed errors, or duplicate state masks).
- **Scope**: Traces to the task or zero-risk cleanup in touched code/config.
- **Security**: Auth/permissions (reject weak or user-suggested default credentials; protect state-changing requests against cross-site forgery), untrusted input, injection safety, safe client errors (no raw internals), and zero secret/PII exposure or echoing in reports (redact values and advise rotation + history check per `CORE.md` `Never`).
- **UX**: Touched or audited human-facing surfaces satisfy `gates/ux.md`.
- **Edge cases**: Null, empty, boundary, race, and error paths handled explicitly.
- **Bounds & accuracy**: Explicit limits on loops, retries, payloads, concurrency, data scans, retention, and cost/scale growth; preserves data integrity and aggregation accuracy.
- **Lifecycle & resilience**: Cleans up resources, listeners, and background work; survives restarts; protects critical systems against single points of failure, data loss, and accidental deletion.
- **Contracts**: Write retries/idempotency and backward compatibility unless breaking changes were approved.
- **Modernity & config**: Stable codebase-aligned idioms, no premature abstractions, no hardcoded env values, and deprecation handling per `CORE.md` `Hygiene`.
- **Tests**: New or modified tests satisfy `gates/verify.md` test value and test integrity rules.
- **Anti-slop**: Strips dead or unused code, unjustified suppressions, debug logs, narrating comments, and prose that breaks `CORE.md` `Writing`.
- **Proportionality**: Reports real defects, bottlenecks, UX/visual-polish gaps, or stale/placeholder project instructions; skips only subjective code-style nitpicks with no user, correctness, or maintainability impact.

## Exit

- **After edits / live actions**: Fix violations in scope silently (respect `CORE.md` `Precedence` and logged overrides in `Risks`; ask first if a fix raises risk or approval scope).
- **Read-only (0 edits)**: Rank findings (`Critical` > `High` > `Medium`; `Low` allowed for UX audits) with location, violated rule, concrete failure/impact scenario, and minimal fix. Tailor to audit goal (trust boundaries for security; failure modes, data protection, and cost drivers for reliability/ops). Always list verified scope and blind spots (state explicitly if no real defects exist).

# Debug Gate

- **Trigger**: Bugs, regressions, or performance, size, or cost bottlenecks (change tasks or read-only investigations; audits use `gates/review.md`; skip obvious typos).
- **Blocked until**: Root cause or bottleneck is proven with exact location and evidence (except a `Pre-Flight (2)` override or approved diagnostic instrumentation).

## Rules

- Never make shotgun or speculative edits.
- If root cause cannot be proven, STOP and do not guess (in the verify-fix loop, follow `gates/verify.md`'s pivot rule). State the top 1–2 hypotheses, missing evidence, and minimal diagnostic step.
- **Bugs**: Capture a failing test or exact reproduction before editing (0 edits if read-only). If target runtime or intermittent failure is unavailable locally, prove via logs, static trace, or approved instrumentation and verify via `gates/verify.md`.
- **Performance / size / cost**: Record a baseline and identify dominant bottlenecks before editing. If live profiling is unavailable, prove them structurally from code/config and put before/after steps in the `gates/verify.md` Manual Test Plan (or in Exit if read-only). On stretch or open-ended goals, eliminate dominant bottlenecks iteratively until hitting the target, diminishing returns, an `Ask first` boundary, or a proven technical floor.
- Fix the root cause, never symptom patches (for example, arbitrary sleeps to mask races, swallowing errors, or widening catches to hide bad state).

## Exit

- Root cause/bottleneck (location + evidence), why the fix resolves it (or minimal fix direction if read-only), how verification proves it (or measurement steps if read-only), and any proven technical floor or remaining dominant bottleneck if a stretch target cannot be met safely.

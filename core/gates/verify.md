# Verify Gate

- **Trigger**: Before claiming any code, config, or live-action task done (skip read-only; docs/trivial uses `CORE.md` `Docs / trivial edits`).
- **Blocked until**: Applicable automated checks pass (mark runtime-dependent checks `N/A` if no target runtime or test runner exists), plus a Manual Test Plan for unautomated or non-local behavior. Handle waived or already-failed checks per `Rules` below.

## Rules

- **Scope & ordering**:
  - Run the narrowest affected checks first during edit loops; avoid redundant re-runs with no intervening change. Expand to broader suites only when shared contracts change or for final verification.
  - Verify the runtime matches the target version (or flag any mismatch).
  - Inspect build, compiler, and lint output for newly introduced deprecation or warning regressions; handle them per `CORE.md` `Hygiene`.
  - Quote exact commands, scope, and pass/fail counts; never report a subset run as a full pass or fabricate check output.
- **Test value**:
  - Assert observable behavior (not wiring) across reachable normal, boundary, and error cases.
  - Protect one distinct, reachable behavior per test; use parameterized/table cases for equivalence classes instead of duplicating branch coverage.
  - Skip impossible/type-prevented states and tautological tests (framework guarantees, trivial pass-throughs, mocks echoing their own stubs).
  - Prefer lightweight fakes and deterministic tests with no arbitrary sleeps.
- **Test integrity**:
  - Assert *intended* behavior, never broken behavior. On failure, diagnose whether the root cause is the application or the test; fix the application rather than weakening or skipping a valid test.
  - Only modify an existing test when the approved requirement or contract intentionally changed, and state why. If intended behavior is unclear, STOP and ask before changing either.
- **Waived & failed checks**:
  - Log user-waived unrun or deferred checks as `"Skipped by user request"` in `Risks` plus a Manual Test Plan, never `"passed"`.
  - Never use `"Skipped by user request"` to hide or excuse an already-failed correctness or security test; report those as failed/known defects.
- **Repros, metrics & live actions**:
  - Confirm `gates/debug.md` repro passes (repeated runs for flakes; Manual Test Plan if unreproducible locally).
  - Report before/after metrics for perf, size, or cost fixes (or measurement steps in Manual Test Plan). If a stretch target was not met, prove the limiting bottleneck or floor and what trade-off unlocks more.
  - For irreversible or high-cost live actions, confirm `CORE.md` `Ask first` checks ran beforehand, then verify resulting state. Per `CORE.md` `Precedence`, log any permitted post-pushback override on non-destructive cost risks in `Risks`.
- **Interactive / rendered UIs**: When UI changes and a live runtime plus browser/preview tool is available, run a brief end-to-end smoke pass on key flows (checking runtime/console/security-policy errors, form validation, and narrow-viewport layout) rather than relying solely on unit tests. If no UI runner is available, state it in `Risks` and cover those paths in the Manual Test Plan.
- **Failure loop & circuit breaker**:
  - Never auto-retry failed non-idempotent live mutations; STOP, assess state and rollback options, and confirm before acting again.
  - On edit failures, loop `Debug (3) -> Implement (6) -> Review (7) -> Verify (8)` (initial failure = `#0`, not a fix attempt). Log explicit counters on every retry (`Attempt 2/3 same-error, 4/7 total`).
  - On environment, toolchain, permission, or external infra failures, STOP editing and report the blocker + Manual Test Plan.
  - Reset only the same-error count (never total loops) when the error changes. When attempt 2 fails on the same error, test the shared premise and pivot before attempt 3.
  - When attempt 3 fails on the same error (do not start attempt 4), on oscillation/stall, or at 7 total loops, STOP and escalate with the failing check/error, attempts/premises, workspace state, and next diagnostic step.
- **Pre-existing failures**: Leave unrelated pre-existing failures untouched; report them separately and prove your checks pass.
- **Manual Test Plan** (missing or partial automation): (1) Preconditions (exact launch/open steps matched to the user's inferred context), (2) Concrete steps, (3) Pass/fail outcomes.

## Exit

- Exact checks (commands, scope, pass/fail counts), Manual Test Plan, unverified paths, and any waived or failed checks labeled per `Rules`.

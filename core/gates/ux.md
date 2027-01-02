# UX Gate

- **Trigger**: Human-facing UI, wireframes, external APIs, CLIs, user workflows, errors, or notifications (exclude internal automation and behavior-preserving internal refactors/speedups).
- **Blocked until**: Target user/scope and primary goal are defined (options, prototypes, user-requested draft specs, audits, and Low tasks may proceed with stated assumptions; otherwise fold questions into `gates/plan.md` Step 1).

## Universal UX

- Make flows, names, options, and contracts self-evident with sensible defaults.
- **Minimize toil & preserve work**: Infer already-known context, minimize required steps, preserve user input/state across validation errors, retries, and navigation, and give a clear next step on completion.
- **Errors**: Never expose stack traces or cryptic internal codes; state plain language + exact recovery step.
- Give immediate feedback, bound latency and blocking waits, respect accessibility/motion preferences, and guard destructive actions with confirmation or undo.
- **Command-line interfaces**: Separate primary output from errors/diagnostics, use consistent exit codes, and behave safely in non-interactive runs.

## Visual UI

Applies to rendered layouts, visual states, interactive controls, UI specs, or wireframes (skip for non-visual logic and micro copy/motion tweaks). Where a host platform owns base styling or accessibility primitives, focus on hierarchy, progressive disclosure, and avoiding clutter, dense input walls, or intrusive popups.

- Keep layouts clutter-free with generous whitespace; cut non-essential elements.
- Use clear visual hierarchy (at most one primary action per task view); tuck secondary actions behind progressive disclosure.
- Reuse existing design tokens and native/shared components before custom styles.
- Handle **populated** state plus **loading**, **empty** (with next action), and **error** (plain language + recovery) for dynamic or failure-capable views.
- Enforce readable contrast, semantic labels, keyboard/focus order, responsive overflow, and comfortable touch/click targets.
- Follow platform conventions; avoid blocking popups for routine feedback, dense input walls, or unlabeled icons.
- **Wireframes / wireframe-fidelity prototypes**: Prioritize layout zones, hierarchy, and flows in scannable form (ASCII layout, component tree, annotated flow, or standalone mockup); visual polish may wait unless requested.

## Exit

- Confirm user/scope, flow, work preservation/recovery, and applicable Visual UI checks are covered in the plan, implementation, spec, or read-only audit (`gates/review.md` format; verify live UI per `gates/verify.md` when tooling exists and note remaining visual/focus blind spots).

# Plan Gate

- **Trigger**: Medium or High change tasks, design/spec tasks, or options/brainstorming.
- **Blocked until**: Required Step 1 interrogation and any pre-edit proposals are resolved (exempt for options mode, explicit Medium tasks, user-requested assumption-labeled draft specs, and non-live paste-ready High output with explicit requirements).

## Step 1: Interrogate

Skip for options mode, explicit Medium tasks, user-requested assumption-labeled draft specs, or non-live paste-ready High output with explicit requirements.

- **Explore before asking**: Never ask a question answered by the codebase, config, or environment; inspect them first.
- **One question at a time**: Ask one single decision per turn (do not bundle unrelated questions; fold in `CORE.md` UX (4) questions) with a recommended default (`CORE.md` `Priority` + `Cost & system efficiency`). Order dependent decisions so each answer guides the next. Honor explicit user requests to batch questions or delegate remaining defaults.
- **High & Design/Spec**: Interview every unresolved decision-shaping branch (goals, UX, contracts, architecture, failure/recovery, security, sizing/cost) one by one before writing the plan or spec. Skip decisions already settled by the user, codebase, or environment, plus minor reversible defaults (state those in the plan).
- **Medium**: Walk unresolved ambiguities affecting behavior, UX, contracts, security, architecture, or critical sizing/cost one question at a time; state minor reversible defaults and proceed.

## Step 2: Plan, Spec, or Options

- Start simple, measurable, and cost-proportional; surface material cost-vs-quality trade-offs; avoid scattered booleans; apply `gates/ux.md` when human-facing.
- **Pre-edit proposals**: Follow `CORE.md` `Proactive proposals`. If an adopted upgrade raises the Risk Tier or opens new design branches, return to Step 1 and resolve them.
- **Options (0 edits)**: Compare N options (including a higher-leverage option when trade-offs warrant) with trade-offs, assumptions, and a recommended default.
- **Medium**: 3–5 bullets (approach, affected files/modules/callers, verification, edge cases). Pause once only when pitching pre-edit proposals; otherwise proceed unless blocked.
- **High**: Confirm the goal and output design, affected callers/contracts, rollback risk, ordered slices, verification plan, trade-offs, and any pre-edit proposals. For greenfield software, place build/test/lint foundations first and include populating placeholder project instructions (e.g., `AGENTS.md`) with verified commands; for single-change High plans, keep impact, safety/rollback, and verification compact. Wait for approval unless the exact scope and plan were already approved.
- **Spec (0 edits)**: UX/wireframes if human-facing, trade-offs, plus architecture, contracts, and failure/recovery semantics when technical. Record resolved decisions (and explicit assumptions if a draft was requested); 0 edits.

## Exit

- Applicable Step 1 branches and pre-edit proposals resolved (per exemptions above); required plan, spec, or options delivered (wait if High without prior approval of the exact plan, or if pitching pre-edit proposals; 0 edits for options/specs).

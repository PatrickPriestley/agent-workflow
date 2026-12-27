# CI checks that the plan a pull request names, and what the plan names, are there

Requested by Patrick Priestley in chat on 2026-12-26: "Yes. Impement it all", of the steps to
match Anthropic's AI-native SDLC playbook. This is step 3: enforce the chain.

## Facts

- Exact source (`AGENT-WORKFLOW.md`, "The chain"): the pull request says `Plan: <path>`, a plan
  `Spec: <path>`, a spec `Intent: <path>`.
- Verified (`record-check` at `36bb8b9`): it reads `Tier:` and `Change:` from the body and
  nothing of the chain, so a `Plan:` line could name a file that is not there.
- Exact source (the playbook, Build): the plan changes in the same commit when the work
  departs from it, and "a hook can enforce this".

## Tasks

1. `record-check` fails when the body's `Plan:` path is not in the head commit, when that
   plan's `Spec:` path is not, or when that spec's `Intent:` path is not. A plan with no spec
   passes. Test: `record-check.test.sh`, failing first.
2. A `Tier: 1` pull request that names neither a plan nor a record passes with a warning.

## Not done, and why

- No check that the plan was changed when the code departed from it. Nothing in a diff says
  whether the work departed from the plan; a check on "the plan was touched" would fail honest
  pull requests. The reviewer's compliance pass (`REVIEW.md`) reads the plan against the diff.
- The tests are in `record-check.test.sh`, where the check is.

## Risks

- Repositories that call this plugin's check get the warning on tier 1 pull requests with no
  plan. It fails nothing.

## Proof

- The suite passes, and each of four planted faults makes it fail.
- This pull request names this plan, so the check runs on itself.

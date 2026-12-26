---
id: 2026-12-25-retire-intent-spec-plan
tier: 1
status: open
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to a draft PR retiring intent, spec and plan)
approvers: []
---
# The intent, spec and plan skills are retired in favour of one change record

## Goal

"I feel like this is slowing development down." Work that needs agreement gets one document
and one approval, not three documents, two interviews and three pull requests before code.

## Probed facts

- Exact source (the three skills): a change needs an intent, a spec and a plan, each accepted
  by a merge of its own, then the code's pull request. Two of them ask one question a message.
  A change declared small still needs three pull requests.
- Exact source (`docs/design/2026-11-07-one-record-sdlc.md`, Rollout, step 6): retire them once
  two tier 2 changes have gone through the single record. Ten records here are tier 2 and
  approved; four of them are done.
- Exact source (`PatrickPriestley/herdlc` at `a5f77af`): it keeps its own copies of the three
  skills and of the green-phase hooks, so it does not need these.
- Not measured: how long the three skills take. They stop for a person, so no eval ran them.

## Decisions

- The skills and the green-phase hooks are deleted. Rejected: leaving them marked as old, since
  an agent chooses a skill by its description and would still find them.
- What replaces them is tier 2 of the `change` skill, in the `change-record` plugin. The rules
  file says what to do where that plugin is not installed.
- `install.sh` removes the links it made to the three. Rejected: leaving them, which would point
  at nothing. A link to anywhere else, such as `herdlc`'s copy, is not touched.
- `feature-loop` stays as it is, until Harbor has measured it.
- Tier 1: `git revert` undoes it, and nobody but the requester is known to use it.

## Tasks

1. Delete the skills, and change what names them: the rules, the README, `install.sh`, `test.yml`
   and the agent allowlists. Tests: `install.test.sh` and `evals/context.test.cjs`, which fail
   today because the skills are there and linked.

## Checks

- Every suite of the `test` workflow passes.
- An install over an older one leaves no link to a retired skill, and keeps a foreign one.

## Outcome


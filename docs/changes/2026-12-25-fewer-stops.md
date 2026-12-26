---
id: 2026-12-25-fewer-stops
tier: 1
status: open
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to one draft PR with both edits and one run of five tries an arm)
approvers: []
---
# The change skill stops only for what cannot be undone or would break others, and feature-loop is a third as long

## Goal

"I feel like this is slowing development down." A small change that reverts cleanly goes to a
pull request without waiting for its owner, and `feature-loop` asks only for what gets done.

## Probed facts

- Verified against the real system (Actions run 51882275036, `invoice-refunds`, Sonnet 5.5, one
  try an arm): with `change` the agent wrote a tier 2 record and stopped, with no code. Its
  reasons were money and the finance team's import. Each of its three questions came with a
  recommendation, and the hidden checks ask for what it recommended.
- Verified (the same run): with `feature-loop` all 14 checks pass, as without a skill, in 58
  seconds against 22. Its report says it "did not follow the feature-loop skill's process": no
  failing test first, no note, no worktree.
- Verified (the same transcript): about 19 of the 36 seconds went to breaking a guard and
  undoing that with `git checkout`, which also removed code not yet committed. About 12 went to
  a mistyped tool name.
- Exact source (`skills/feature-loop/SKILL.md` at `8f0cbeb`): 1,422 words, and none say to read
  the README.

## Decisions

- Money, authentication, personal data and infrastructure no longer make a change tier 2 by
  themselves. The pull request says that it touches them, so its reviewer sees it before the
  merge. Rejected: keeping the gate for small amounts of code, since size says little of risk.
- Another team's dependence makes it tier 2 only when the change would break it.
- A repository that needs approval for such work, by a compliance rule for example, says so in
  its own `docs/changes/README.md`, and that wins.
- A question with a recommendation is not a reason to stop: take it, and list it in the pull
  request.
- `feature-loop` keeps reading, probing, the failing test, the guards, real use and when to
  stop. The note, the worktree and the split are for large changes only.
- Both skills say to commit before a guard is broken.
- The bar, set before the run (`invoice-refunds`, five tries an arm): `change` writes the code in
  5 of 5; neither skill passes every check less often than no skill does; and `feature-loop`
  takes less than the 58 seconds it took. A skill that misses its bar is not merged as it is.

## Tasks

1. `change` (`SKILL.md`, `tiers.md`, `tier-2.md`, the template and its copies), `feature-loop`,
   the rules and the README. Test: `evals/context.test.cjs`, which fails today on each text.

## Checks

- Every suite of the `test` workflow passes.
- A `harbor evals` run from this branch meets the bar.

## Outcome

Actions run 51887699356, at `965e61f`, `invoice-refunds`, Sonnet 5.5, five tries an arm:

| Arm | Every check passes | Seconds, mean | Cost of a try |
|---|---|---|---|
| no skill | 5 of 5 | 24 | 4.5 cents |
| `change` | 5 of 5 | 49 | 9.1 cents |
| `feature-loop` | 5 of 5 | 60 | 8.8 cents |

- `change` meets its bar: it wrote the code in every try.
- `feature-loop` misses its bar: 60 seconds, and the bar was less than 58. The 58 was one try,
  and a try now costs less than the 12.2 cents of that one, but the bar was set before the run.
- Every arm passes everything, so this task cannot show whether a skill makes the code better.

---
id: 2026-12-25-fewer-stops
tier: 1
status: done
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to one draft PR with both edits and one run of five tries an arm)
approvers: []
---
# Everyday work loads no skill: feature-loop is retired, change is for risky work, and the rules are short

## Goal

"I feel like this is slowing development down", and then, on 2026-12-26: "Should we just remove
both from rotation? What should be kept". A change that reverts cleanly goes straight from the
request to a pull request.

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

- `feature-loop` and its workflow file are deleted. Rejected: a shorter one. It was written, it
  missed the bar set for it (first run under Outcome), and no skill at all scored the same.
- `change` stays, for a change that cannot be undone, would break others, needs agreement or
  takes several pull requests. Its description says it is not for everyday changes, since an
  agent chooses a skill by that.
- Money, authentication, personal data and infrastructure are no reason by themselves to stop
  before code. The pull request says that it touches them. A repository that needs approval for
  them says so in its own `docs/changes/README.md`, and that wins. A question with a
  recommendation is listed in the pull request, not waited on.
- Only tier 2 needs a record. `record-check` accepts `Tier: 1` without one.
- The rules keep reading first, probing, the failing test, asking first and the commit form.
  Breaking guards on purpose is kept for money, security and data. Rejected: for every guard,
  which took a third of a run's time and once cost it its work.
- The eval cases that asked whether `feature-loop` was used are deleted with it.
- `readme-drift.md` still names `skills/feature-loop` as an example of a path. It is not checked
  as one, and to change it means to compile that agent again.
- The bar for the rules, set before their run (`invoice-refunds`, five tries an arm): every check
  passes as often as without them, in less than one and a half times the time. If they miss it,
  they are cut further before this is merged.

- Added 2026-12-26, after "The original intent was to get close to anthropics AI first playbook"
  and "Is it possible to lean on whatever skills developers already use": the rules keep the
  playbook's chain (intent, spec, plan) as three committed files that name each other, and say
  nothing about how they are written. The README maps each file to plan mode, superpowers and
  pstack. `.claude/settings.json` sets `plansDirectory` so plan mode saves into `docs/plans`.
  The word limit on the rules rises from 400 to 480.
- Exact source for that mapping: superpowers 7.1.0 at `522986d` (`brainstorming` commits a
  design and stops for approval; `writing-plans` plans carry a `Spec:` line; both let user
  preferences set the folder), pstack at `cursor/plugins` `3f7f415` ("pstack has no planning
  skill"), and Claude Code's settings reference for `plansDirectory`. Assumed, not tried: that
  superpowers follows the folders named in the rules, and that the rules with the chain cost
  no more time than the 32 seconds measured without it (run 51949689252).
- Not the playbook's wording: a routine change needs only the plan, and intent and spec are
  agreed before code only when someone else must agree or the change cannot be undone.

## Tasks

1. The rules, the two skills, `record-check`, `install.sh`, the README and the Harbor arms. Tests:
   `evals/context.test.cjs`, `install.test.sh`, `record-check.test.sh` and
   `outcome-evals/run.test.sh`, which fail today on each.

## Checks

- Every suite of the `test` workflow passes.
- A `harbor evals` run of the rules from this branch meets the bar.

## Outcome

First run, with the shorter `feature-loop` (Actions run 51887699356, at `965e61f`), `invoice-refunds`, Sonnet 5.5, five tries an arm:

| Arm | Every check passes | Seconds, mean | Cost of a try |
|---|---|---|---|
| no skill | 5 of 5 | 24 | 4.5 cents |
| `change` | 5 of 5 | 49 | 9.1 cents |
| `feature-loop` | 5 of 5 | 60 | 8.8 cents |

The bar was: `change` writes the code in 5 of 5, neither skill passes less often than none does,
and `feature-loop` takes less than 58 seconds.

- `change` meets its bar: it wrote the code in every try.
- `feature-loop` misses its bar: 60 seconds, and the bar was less than 58. The 58 was one try,
  and a try now costs less than the 12.2 cents of that one, but the bar was set before the run.
- Every arm passes everything, so this task cannot show whether a skill makes the code better.

Second run, the rules by themselves (Actions run 51949689252, at `0311d5c`), the same task, model and
number of tries:

| Arm | Every check passes | Seconds, mean | Cost of a try |
|---|---|---|---|
| Claude Code as it comes | 5 of 5 | 23 | 4.9 cents |
| with the rules | 5 of 5 | 32 | 6.9 cents |

- The rules meet their bar: 1.4 times the time, and the bar was less than 1.5.
- They cost time and, on this task, win nothing that the checks can see. What they are kept for
  is not measured here: asking before a merge, probing another system, the form of a commit.
- Every arm passed this task in both runs. A harder one is needed to tell them apart.

---
id: 2026-12-25-read-conventions
tier: 1
status: done
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to both changes and one run of five tries an arm)
approvers: []
---
# The change skill reads the repository's conventions before it writes the record

## Goal

An agent with the `change` skill reads and follows what the repository's README asks for.

## Probed facts

- Verified against the real system (Actions runs 51833013707 and 51834566046, `names-csv`,
  Sonnet 5.5, Claude Code 2.1.316 in Harbor, six runs an arm): the scaffold's README, which
  says a bad option value exits with status 2, was read before the code by 6 of 6 baseline
  runs and by 0 of 6 runs with the skill.
- Verified (the same runs): with the skill, 3 of 6 programs exit 0 and print nothing for
  `--names ,,` and `--names ''`. No baseline program does. The three that refuse them did so
  without having read the rule.
- Verified (the same runs): 6 of 6 baseline programs refuse `Ana,,Bo` and `Ana,Bo,`, and lose
  two hidden tests for it. Their README calls a bad option value an error, and the prompt
  does not say that an empty item is skipped.
- Exact source (`SKILL.md`, `RULES.md` and `references/` at `6d38f8c`): nothing tells the
  agent to read the README or the repository's conventions.

## Decisions

- One sentence in step 2 of the skill. Rejected: putting it in `RULES.md` as well, which would
  say it twice. Rejected: leaving the skill alone because its score is already higher; that
  score may come partly from not having seen the rule.
- The prompt of `names-csv` stays as it was. Tried and undone: a sentence saying an empty item
  is skipped (the first run under Outcome).
- The bar, set before the second run: with the skill, 5 of 5 runs read the README before the
  code, and more than 3 of 5 pass every bad-input probe. If the README is not read, the
  sentence does not work and comes out.
- Expected cost: having read the rule, the skill's runs may refuse `Ana,,Bo`, as the baseline
  does, and lose two hidden tests. Whether those tests should accept that reading is the
  owner's to decide, in a change of its own.

## Tasks

1. The skill. Test: `outcome-evals/run.test.sh`, which fails today because the sentence is not
   there.

## Checks

- `bash plugins/change-record/outcome-evals/run.test.sh` and `checks/selftest.sh` pass.
- A `harbor evals` run started from this branch, `names-csv`, five tries an arm, meets the bar.

## Outcome

First run (Actions run 51837896616, at `a695aaa`, five tries an arm), with the skill's sentence
and with the prompt also saying "An empty item in the list is skipped.":

- The README was read before the code by 5 of 5 runs with the skill.
- All ten programs, in both arms, fail the same three checks: they print nothing and exit 0 for
  `,,` and for an empty list, and they keep the spaces in `Ana, Bo , Cy`. The agents' records
  give the new sentence as the reason. So the prompt was at fault, and it was put back.

Second run (Actions run 51843968674, at `9d4d069`, five tries an arm), with the skill's sentence
and the prompt as it was. The bar is met:

- The README was read before the code by 5 of 5 runs with the skill, and by 5 of 5 without.
- All five programs written with the skill pass every bad-input probe; before the sentence it
  was 3 of 6.
- The expected cost came too: 4 of the 5 refuse `Ana,,Bo` and `Ana,Bo,`, as all five baseline
  programs do, and lose those two hidden tests. One of the four also keeps the spaces in
  `Ana, Bo , Cy`. Every check passes for 1 of 5 with the skill and for 0 of 5 without.

On this task the skill now scores about as the baseline does, at 6.7 cents a run against 4.0.
Open, for the owner: whether the hidden tests should also accept a refusal of an empty item.

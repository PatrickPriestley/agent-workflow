---
id: 2026-12-25-read-conventions
tier: 1
status: open
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to both changes and one run of five tries an arm)
approvers: []
---
# The change skill reads the repository's conventions before it writes the record

## Goal

An agent with the `change` skill follows what the repository's README asks for. The outcome
task that showed it does not, `names-csv`, also says what an empty item means, so that
following the README cannot cost it a hidden test.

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
- The prompt of `names-csv` says an empty item is skipped. Rejected: accepting either reading
  in the hidden tests, which would then check less. A list with no name in it stays unsaid,
  since that is what the README's convention decides.
- Scores of `names-csv` from before this change are not comparable with later ones. The
  committed matrix of 2026-11-14 stays as it was, with a note beside it.
- The bar, set before the run: with the skill, 5 of 5 runs read the README before the code,
  and more than the earlier 3 of 6 pass every bad-input probe. If the README is not read, the
  sentence does not work and comes out.
- What the run cannot show: the prompt and the skill change together, so a better score is
  not the sentence's alone. They are separate commits, so the prompt can be measured by itself.

## Tasks

1. The prompt, then the skill. Test: `outcome-evals/run.test.sh`, which fails today because
   neither text is there.

## Checks

- `bash plugins/change-record/outcome-evals/run.test.sh` and `checks/selftest.sh` pass.
- A `harbor evals` run started from this branch, `names-csv`, five tries an arm, meets the bar.

## Outcome


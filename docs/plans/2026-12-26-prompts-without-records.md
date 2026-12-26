# Harbor's instructions no longer ask for a change record

Requested by Patrick Priestley in chat on 2026-12-26: "Yes and then fix the issue you noticed",
of the five older prompts that tell the agent to use a change record id.

## Facts

- Exact source (`outcome-evals/tasks/*/prompt.md`): each of the five says "Use the change
  record id `2026-11-14-<task>`, that is `docs/changes/2026-11-14-<task>.md`."
- Exact source (`AGENT-WORKFLOW.md` since pull request 125): a routine change needs no record.
- Exact source (`checks/selftest.sh`, requirement R10 of record `2026-11-08-outcome-evals`,
  and `run.test.sh`): the November harness, `run.py`, needs that sentence in the prompt.
- Verified (2026-12-25, pull request 120): one sentence added to a prompt changed the result
  of every trial. So this one is expected to move the numbers, in both arms.

## Tasks

1. `harbor/build.sh` writes each instruction from the prompt without that sentence. The prompt
   files, and so the November harness, are as they were. Rejected: editing the prompts, which
   breaks R10 and the harness's tests. Test: `outcome-evals/run.test.sh`, failing first.

## Risks

- Results before and after this change are not comparable on the five older tasks.
- The starting repository of those tasks still holds `docs/changes/README.md` and a template,
  so an agent may write a record anyway. That file says a tier 1 change needs none.

## Proof

- The suite passes; `harbor lint` passes on the six built tasks.
- The controls on the pull request.
- Verified (Actions runs 51987494748 on main and 51987497139 on this branch, six tasks, Sonnet
  5.5, three trials a task and arm, $3.30 in all):

  | | Claude Code as it comes | With the rules |
  |---|---|---|
  | With the sentence: all checks pass | 12 of 18 | 11 of 18 |
  | With the sentence: probes, mean | 1.00 | 1.00 |
  | Without it: all checks pass | 6 of 18 | 10 of 18 |
  | Without it: probes, mean | 0.62 | 1.00 |
  | Without it: seconds on the five older tasks | 10 | 19 |

  Without the sentence, Claude Code as it comes is about twice as fast on the five older tasks
  and leaves out the refusals (a list of commas only, a file that is not there, a negative
  count). With the rules every probe still passes. So the sentence was doing part of the
  rules' work for the arm that is meant to have none.
- In both runs and both arms, 3 of 3: `defect-whitespace` fails on a name of spaces only, and
  `names-file` on a byte order mark. Those two tasks cannot tell the arms apart today.
- Three trials are few: `names-csv` with the rules went from 2 of 3 to 1 of 3, on one check.

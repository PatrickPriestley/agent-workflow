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
- Not shown without a paid run: what the change does to pass rate, time and cost.

# Harbor runs each week and when the rules or a skill change, and its result gates

Requested by Patrick Priestley in chat on 2026-12-26: "Yes" to a draft pull request that runs
Harbor weekly and on changes to the rules and skills, with no paid run until he approves one.
It follows the playbook's Test stage: evals on a schedule and on configuration changes, with
the change gated on the pass rate.

## Facts

- Verified (Actions run 51962091430): one task, two arms, five trials cost 66 cents, so a
  trial costs 5 to 8 cents.
- Exact source (`harbor-evals.yml` at `6dfa1ce`): the live job runs only when started by hand,
  and `report.py live` exits 0 whatever the scores.
- Assumed: a `pull_request` run from a fork gets no secret. The script refuses forks anyway.

## Tasks

1. `harbor/auto.sh` decides whether a run may spend: always when started by hand; on a schedule
   or a pull request only when the repository variable `HARBOR_AUTO` is `true`; on a pull
   request only from this repository, and only when it changes `AGENT-WORKFLOW.md`, `skills/`
   or `plugins/*/skills/`. Test: `outcome-evals/run.test.sh`, failing first.
2. `report.py gate` exits 1 when an arm passes fewer trials of a task than Claude Code as it
   comes. `live` still gates nothing. Test: the same suite.
3. The workflow gains a Monday schedule, `skills/**` in its paths, the task `all`, and defaults
   for a run nobody started: every task, the rules arm, three trials. Test: the same suite.

## Risks

- Cost once the variable is on: six tasks, two arms, three trials is 36 trials, about $2 to
  $3 a run, and at most $36 (one dollar a trial). A pull request reruns on each push.
- Three trials are few. A task that passes four times in five will fail the gate now and then.
- Six tasks, where the playbook asks for 20 to 50.

## Proof

- `run.test.sh` passes, and each of six planted faults in the new code makes it fail.
- The controls on the pull request. No live run: the variable is not set.

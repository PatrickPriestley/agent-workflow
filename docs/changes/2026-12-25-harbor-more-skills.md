---
id: 2026-12-25-harbor-more-skills
tier: 1
status: done
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to a skill to choose, times and failed checks in the report, and one realistic task)
approvers: []
---
# Harbor compares the feature-loop skill too, on a task with more than one file, and says how long each run took

## Goal

"I feel like this is slowing development down", of `feature-loop`, `intent`, `spec` and `plan`.
The Harbor workflow can put a number on the first of them, against `change` and no skill.

## Probed facts

- Verified against the real system (22 saved trials of `names-csv`, 2026-12-25): with the
  `change` skill a run took 30 seconds on average, and without it 20.
- Exact source (`skills/feature-loop/SKILL.md`, step 2): the work is done in a worktree of its
  own. Harbor's artifact was `/app` without `.git`, so work committed in a worktree would
  have been scored as nothing done.
- Exact source (`skills/intent`, `spec` and `plan`): each stops for a person, one question a
  message, and is accepted by a merge. A run with nobody there cannot finish one.
- Probed (the new task's checks): the reference passes all 14; the naive patch fails each of
  the 10 traps and passes the 4 plain checks.

## Decisions

- One task is added, `invoice-refunds`: eight small files, conventions in the README, and
  callers of the changed status that the prompt does not name. It is a Harbor task only.
  Rejected: adding it to the November matrix, whose tools all assume `greet.py`.
- Each hidden check says where an agent could have learned it. Today two checks of `names-csv`
  marked a fair reading wrong.
- The scorer takes the finished work from the checkout, or, when that is untouched, from the
  branch committed to last. Rejected: telling the agent where to work, since a sentence added
  to a prompt changed the results today (record `2026-12-25-read-conventions`).
- `intent`, `spec` and `plan` are left out, as they cannot run alone.
- The feature-loop copy carries `AGENT-WORKFLOW.md` and `pr-size` inside its folder, since it
  names both. An installed copy has the rules from the start of the session, so this is close
  to real use and not the same.

## Tasks

1. `harbor/tasks/invoice-refunds`, `build.sh`, `find-work.sh`, `report.py` and the workflow.
   Test: `outcome-evals/run.test.sh`, which fails today because none of this is there.

## Checks

- `bash plugins/change-record/outcome-evals/run.test.sh` and `checks/selftest.sh` pass.
- The `harbor evals` controls on the pull request: 18 trials, each as it must be.

## Outcome

```
$ bash plugins/change-record/outcome-evals/run.test.sh | tail -1
passed=133 failed=0
$ bash plugins/change-record/outcome-evals/harbor/controls.sh "$d/build" "$d/jobs"; echo $?
0
```

18 control trials scored as they must, in local Docker on a stand-in base image. Two more, with
the reference committed only in a worktree outside `/app`, scored 1. Six guards were broken
in turn; one survived (the newest branch, not the oldest) and its test was made to tell them
apart. No model was run: what `feature-loop` does in Harbor, and what a trial of
`invoice-refunds` costs, are not known yet.

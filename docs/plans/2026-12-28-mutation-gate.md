# A surviving mutant fails the pull request unless its plan or record gives a reason

Requested by Patrick Priestley in chat on 2026-12-28: "yes, add the CI gate for survivors",
to the offer of "a CI gate that fails on survivors the change record does not account for".

## Facts

- Exact source (`.github/workflows/mutation.yml` at `f52f9de`): the job is report only. It runs
  `bin/mutate` without `--strict`, so it passes whatever survives, and the report goes to the
  job summary.
- Exact source (`plugins/change-record/skills/change/SKILL.md`, step 4): "Survivors get a test
  or a reason in the record." Nothing checks it.
- Exact source (`docs/changes/README.md`, and pull requests 130, 131 and 140): a tier 1 pull
  request has no change record. It commits a plan under `docs/plans/`. So the reason has to be
  readable from either.
- Exact source (`bin/probe-score`, `check`): the probe loop scores `mutation` as `caught` only
  when the check's conclusion is `failure`. Report only, it could never catch a planted bug.

## Decisions

- The reason lives in a file under `docs/plans/` or `docs/changes/` that the pull request adds
  or changes, as a list item: `` - `FILE:LINE OP`: why ``, with `FILE:LINE OP` as the report
  prints it. Rejected: the pull request body, which is not versioned, and whose edits do not
  start the job again.
- Only files the range changes are read. Rejected: every plan and record at the head, where an
  old reason could match a new mutant of the same line and operator by accident.
- A survivor is named by file, line and operator. A reason therefore stops matching when the
  line moves, and the survivor has to be looked at again. Rejected: matching on the mutated
  code, which mutmut does not report.
- `bin/mutate` reads the reasons itself (`--reasons GLOB`) and reports such a mutant as
  `accepted`; `--strict` then fails only on the rest. Rejected: a second script over the JSON,
  which would need its own text report.
- The tests go into `bin/mutate.test.sh`. Rejected: a new test file, which each agent
  workflow's allowlist and lock file would have to list.

## Tasks

1. `bin/mutate --reasons GLOB` (repeatable). Test: `bin/mutate.test.sh`, section 7, which fails
   today because the option is a usage error.
2. `mutation.yml` runs it with `--strict` and `--reasons` for `docs/plans/*.md` and
   `docs/changes/*.md`. Test: `bin/mutate.test.sh`, section 8, which fails today because the
   workflow has neither.
3. The `change` skill and the plugin README say where the reason goes.

## Risks

- A pull request can still pass by writing a poor reason. The reason is in the diff, for the
  reviewer to read; the gate only makes sure one was written.
- The workflow and `bin/mutate` run from the pull request's own head, so a pull request can
  weaken the gate it is checked by. That is true of every `pull_request` check here.
- Not gated, as before: a changed script with no test beside it (`no test`), a file whose test
  fails on the head, mutants past `--max 60` or the deadline, and `bin/mutate` itself, which is
  Python without a `.py` name.
- `bin/mutate` mutates every changed line, more than the guards rule 4 names. Expect survivors
  that need a one-line reason and no test.

## Proof

- `bash bin/mutate.test.sh` passes, with mutmut 2.5.1 for the Python part.
- Real use: `bin/mutate` on a scratch branch with a survivor, without a reason (exit 1) and
  with one (exit 0).
- On the pull request, the `mutation` job runs the new command.

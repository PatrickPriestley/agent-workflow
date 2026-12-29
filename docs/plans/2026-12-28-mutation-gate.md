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

- `bash bin/mutate.test.sh`: 82 pass, with mutmut 2.5.1 on Python 3.12 for the Python part (76
  without it). Sections 7 and 8 failed first (commit `8d71e3d`): 19 failures, the option a
  usage error and the workflow without `--strict`.
- Guards: nine broken by hand in `bin/mutate`, one at a time; the suite failed on each (a
  linked file read, the glob ignored, an empty reason taken, a killed mutant accepted, any
  survivor accepted, the line left out of the match, unchanged files read, `--strict` and the
  JSON status ignoring survivors).
- Every single-line test command in `test.yml` passes on macOS (with `TZ=UTC
  LC_ALL=en_US.UTF-8`, which the store's schema test needs on this machine).
- Real use, on a scratch repository with one script and four survivors:

  ```
  $ mutate HEAD~1..HEAD --strict --reasons "docs/plans/*.md"
  greet: tested by greet.test.sh
    greet:3  -n -> -z                     SURVIVED  [[ -z "${LOUD:-}" ] && echo HI]
    greet:3  && -> ||                     SURVIVED  [[ -n "${LOUD:-}" ] || echo HI]
    greet:3  delete guard                 SURVIVED  [:]
    greet:4  exit 0 -> exit 1             SURVIVED  [exit 1]
  mutate: 0 of 4 mutants killed, 4 survived, 0 accepted with a reason, 0 invalid, in 1 file(s)
  mutate: 4 surviving mutant(s) with no reason. Kill each with a test, or give the reason in a file this range changes that matches docs/plans/*.md:
    - `greet:3 -n -> -z`: <why no test should notice this>
    ...
  exit 1
  $ # after committing docs/plans/p.md with four reasons
    greet:3  -n -> -z                     accepted  (LOUD is a debugging aid, not behaviour)
    ...
  mutate: 0 of 4 mutants killed, 0 survived, 4 accepted with a reason, 0 invalid, in 1 file(s)
  exit 0
  $ mutate --reasons
  mutate: usage: mutate [BASE..HEAD] ... [--reasons GLOB]...
  exit 2
  ```

## Review

`agent-review code`, complete with its end marker. `Reviewed by: codex gpt-6-astra (Codex
default)`. Five findings, each probed:

1. No evidence from a real runner. True, and still open: see Not verified.
2. A reason's text could start a workflow command in the step log (`::warning::` as the file
   name of a reason that matches nothing, `##[warning]` inside a reason). Confirmed by a
   failing test. Every line of the text report now goes through one function that breaks both
   forms, and a code fence. This also covers file names and mutated code, which the report
   printed before this change.
3. Reasons were read from the worktree after the tests had run there, so a test could write
   its own. Confirmed by a failing test. They are now read from the head commit, before any
   test runs.
4. Two mutants of one operator on one line shared a name, so one reason accepted both.
   Confirmed by a failing test. They are now numbered (`-n -> -z #1`).
5. A list item in a code fence counted as a reason. Confirmed by a failing test. Fences and
   HTML comments are skipped.

Each fix's guard was then broken by hand, and the suite failed.

A second pass by the same reviewer, complete, repeated finding 1 and added one: a fence of four
backticks was closed by a line of three, and a fence line with text after it closed a fence.
Confirmed by a failing test, and fixed: a fence closes only on its own character, at least as
long, with nothing after it.

A third pass, complete, found two more ways to hide a fenced example from the parser. Both
are open, and minor: after two rounds of fixes the parser is not chased further.

- An HTML comment is removed before fences are read, so inside a fence a line of
  ```` ``` <!-- x --> ```` closes it.
- A closing fence indented four or more spaces closes the fence; in Markdown it does not.

Either takes a plan written to mislead, and such a plan can more simply give a poor reason.
The reviewer of the pull request reads the plan either way.

## Not verified

- The workflow step has run only as text under `bash -e -o pipefail` with a stand-in for
  `bin/mutate`, not on a runner with a survivor. This pull request changes no file that
  `bin/mutate` mutates, so its own `mutation` job will report nothing to gate.

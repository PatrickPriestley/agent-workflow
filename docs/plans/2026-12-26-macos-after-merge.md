# A pull request runs its tests on Linux alone; macOS runs after the merge

Requested by Patrick Priestley in chat on 2026-12-26: "Yes" to a draft pull request that runs
the macOS jobs only on pushes to main.

## Facts

- Verified (the last 200 workflow runs, 2026-12-26): `test` takes 14 minutes at the median and
  failed 3 times in 19. Each failure was a macOS job that no runner took ("The job was not
  acquired by Runner of type hosted even after multiple attempts"), with no step run.
- Verified: that held the merges of pull requests 119, 124, 125 and 126. On 126 the jobs
  passed on the third attempt, about 45 minutes after the Linux jobs.
- Exact source (`test.yml` at `14bfde6`): a private repository already leaves macOS out of a
  pull request, for cost.

## Tasks

1. One expression in `test.yml`, used by the `test` and `change-record` jobs: Linux on a pull
   request; Linux and macOS on a push to main and on a run started by hand.
   Test: `bin/ci-workflow.test.sh`, failing first.

## Risks

- A fault that shows on macOS alone is found after the merge, on main, and not before.
  Before merging a change that might behave differently there (`sed`, `date`, `stat`, bash
  3.2), start `test` by hand on the branch.
- A macOS job on main can still be left without a runner. It then holds nothing.

## Proof

- `bin/ci-workflow.test.sh` passes.
- On the pull request, `test` and `change-record` each show one job, on Linux.

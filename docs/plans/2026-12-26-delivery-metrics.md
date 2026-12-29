# A weekly report of how work got to main

Requested by Patrick Priestley in chat on 2026-12-26: "Yes. Impement it all", of the steps to
match Anthropic's AI-native SDLC playbook. This is step 6: metrics.

## Facts

- Exact source (the playbook): each stage has measures, and the advice is to pick one a stage
  first. It names first-pass CI success, the time from plan approval to a merged pull request,
  and the eval pass rate among them.
- Verified (repository at `36bb8b9`): nothing here measures any of them. `probe-report`
  reports on the review loops and the agents, from the transcript store.
- Verified (GitHub API, 2026-12-26): closed pull requests carry their open and merge times and
  their body; workflow runs carry their name, event, branch, conclusion and attempt.

## Tasks

1. `bin/delivery-metrics`: pull requests merged in the window, the median time from opening to
   merging, first-pass CI, and how many named a plan or a change record. Markdown.
   Test: `bin/pr-size.test.sh`, failing first, on fixed JSON.
2. `.github/workflows/delivery-metrics.yml`: Monday, and by hand; read access only; to the
   run's summary.

## Not measured, and why

- Plan approval to merge: nothing records when a plan was approved. Open to merge stands in.
- Rework cycles and review time: both review workflows are switched off.
- The eval pass rate: it is in the `harbor evals` run's own summary.

## Risks

- It reads the last 100 closed pull requests and 200 runs. A busier repository needs paging.
- A run rerun after a runner was not acquired counts as not passing first time. That is the
  intent: it did not.

## Proof

- The suite passes, and each of four planted faults makes it fail.
- Run on this repository for the 3 days to 2026-12-27: 15 merged, 0.4 hours open to merge,
  first-pass CI 8 of 11, 6 named a plan and 9 a change record.

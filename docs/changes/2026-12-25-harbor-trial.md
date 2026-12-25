---
id: 2026-12-25-harbor-trial
tier: 1
status: open
requester: Patrick Priestley
approvers: []
---
# The change skill's outcome evals also run as Harbor tasks, in Docker on GitHub Actions

## Goal

"Can we test out https://docs.harborframework.com/ for agent and skill evals in one of my
repos? Running Docker on gha", and then "install and run in agent-workflow instead", because
Actions minutes are free on a public repository. A trial beside `run.sh`, not a replacement.

## Probed facts

- Probed (`harbor run` 0.31.0 in Docker, and Actions run 51825324634 in evals-template): the
  five outcome tasks work as Harbor tasks. The reference patches score 1; an agent that does
  nothing and the naive patches score 0.
- Probed (the same runs): `harbor run` exits 0 when trials fail, so something else must judge.
- Probed (first local run): the `defect-whitespace` probe reads the repository's first commit.
  A verifier container without `.git` fails the reference patch.
- Supported by Harbor's docs: `--skill` uploads one skill folder, not a plugin, so
  `${CLAUDE_PLUGIN_ROOT}` has no value there. Telemetry is sent unless `HARBOR_TELEMETRY=off`.
- Not probed: a live run. Agent install, skill loading and the key are untested in Harbor.

## Decisions

- The Harbor tasks are generated from `tasks/` and `checks/` at run time. Rejected: committed
  copies, which would drift from the originals.
- The hidden checks run in a separate container, and that image makes the first commit itself,
  so an agent cannot rewrite the history it is judged against.
- Pull requests run only the controls, with no model and no key. A live run is started by hand.
- The live run's evidence is public, as every artifact here is. `report.py` exports a short
  list of text files and removes the key from them.
- The tests go in `run.test.sh`. Rejected: a new suite, which the agent allowlists would have
  to list.

## Tasks

1. `outcome-evals/harbor/` (`build.sh`, `controls.sh`, `report.py`, `score.py`) and
   `.github/workflows/harbor-evals.yml`. Test: `outcome-evals/run.test.sh`, which fails today
   because no Harbor task is built.

## Checks

- `bash plugins/change-record/outcome-evals/run.test.sh` passes.
- The `harbor evals` run on the pull request is green: 15 control trials, each as expected.

## Outcome

The controls run and hold. A live run has not been made: it needs this workflow on `main` and
the owner's word to spend.

```
$ bash plugins/change-record/outcome-evals/run.test.sh | tail -1
passed=113 failed=0
$ bash plugins/change-record/outcome-evals/harbor/controls.sh "$d/build" "$d/jobs"; echo $?
0
$ python3 plugins/change-record/outcome-evals/harbor/report.py controls /nowhere 5; echo $?
report: trials are missing or broke in oracle, nop, naive
2
```

The local control run used a stand-in base image, since Docker Hub could not be reached; the
pull request's run is the first on the pinned one. Guards in `report.py` and `score.py`: six
broken in turn, five caught; the sixth got a test.

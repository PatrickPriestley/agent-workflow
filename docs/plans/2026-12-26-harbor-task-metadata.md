# Each Harbor task says what it is, and gives its image ten minutes to build

Requested by Patrick Priestley in chat on 2026-12-26: "Yes" to a draft pull request that adds
the task metadata and a build timeout to the generated `task.toml`.

## Facts

- Exact source (Harbor's create-a-task tutorial, stored copy of 2026-10-27): fill in the
  author, a difficulty explanation, a category and tags, and set timeouts for the verifier, the
  agent and the environment build.
- Exact source (Harbor 0.31.0, `harbor/models/task/config.py`): `[task]` takes `description`,
  `authors` and `keywords`; `[metadata]` is free; `[environment].build_timeout_sec` defaults
  to 600.
- Verified (`build.sh` at `9253328`): the generated `task.toml` had a name and two timeouts,
  and none of the rest.
- Exact source (each task's `acceptance.py` and `probes.sh`): the traps named in `meta.tsv`.

## Tasks

1. `harbor/meta.tsv` holds one line a task: category, difficulty, keywords, a description and
   why it is as hard as it is. `build.sh` writes them into `task.toml`, with the author and
   `build_timeout_sec = 600.0`, and refuses a task with no line or a line that would break the
   file. Test: `outcome-evals/run.test.sh`, failing first.

## Risks

- The build timeout is Harbor's default written down, so nothing changes in a run.
- The difficulty words are a judgement, not a measurement: all five one-file tasks pass
  without a skill today.

## Proof

- The suite passes, and each of four planted faults makes it fail.
- `harbor lint` passes on the six built tasks, and Harbor's own `TaskConfig` reads each one.
- The controls on the pull request.

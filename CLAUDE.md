# agent-workflow

Working rules for coding agents, the tools that check them, and the evals that measure them.
The rules are `AGENT-WORKFLOW.md`. Read it first; this page does not repeat it.

## Commands, and what a healthy run prints

| To | Run | Healthy |
|---|---|---|
| Test a tool | `bash <path>.test.sh`, the file beside it | last line `passed=N failed=0` |
| Test the rules and this page | `node --test evals/context.test.cjs` | `# fail 0` |
| Rebuild the docs index after adding a page under `docs/` | `bin/docs-index` | `docs-index: wrote docs/README.md (N pages)`; then `bin/docs-index --check` exits 0 |
| Check a pull request body | `plugins/change-record/bin/record-check --body FILE` | `record-check: ok tier=...` |
| Check its size | `bin/pr-size` | `within the 400-line aim` |
| Check the Harbor evals without a model | `bash plugins/change-record/outcome-evals/run.test.sh` | `passed=N failed=0` |

There is no single command for everything: `.github/workflows/test.yml` lists every suite.
Run the suites of the files you changed.

## Where things are

- `bin/`: the tools, each with its `.test.sh`. `plugins/change-record/`: the `change` skill,
  its CI checks and the Harbor evals. `skills/`, `pr-agent/skills/`: the other skills.
- `docs/plans/`, `docs/specs/`, `docs/intent/`: the chain. Plan mode saves into `docs/plans`.
- `docs/README.md` and `*.lock.yml` are generated. `bin/agent-guard` (a hook) blocks edits to
  them, to secret files, and to a failing test once it is committed.

## Before calling work done

Ask the `verifier` subagent, with the plan's path. It runs the change in a fresh context and
reports; it fixes nothing. Then say what is still rough and what you could not check.

## Keeping this page

If an agent makes the same mistake here twice, add one line that prevents it. Keep the page
under a page.

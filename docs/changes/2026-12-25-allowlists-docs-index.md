---
id: 2026-12-25-allowlists-docs-index
tier: 1
status: done
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to a draft PR for the allowlist fix)
approvers: []
---
# The agents that run this repository's tests may run bin/docs-index.test.sh

## Goal

`test` is green on `main` again. It fails at `Agent allowlists`, because
`bin/docs-index.test.sh` was added without being listed.

## Probed facts

- Verified against the real system (the `test` runs on `main` and on pull requests 119, 120
  and 121): `Agent allowlists` fails on Linux and macOS, and names only that file.
- Verified (`gh aw compile` v1.2.2 on an Actions runner, run 51852827690, on unchanged
  sources): a recompile puts `gh-aw-actions/setup` in `ci-diagnose.lock.yml` back from
  v1.4.14, where it is on `main`, to v1.2.2.

## Decisions

- `bin/agent-allowlists-sync` and `gh aw compile` wrote the entries. Of the compiled files only
  the lines that list the test file, and the source hash, are taken. Rejected: the whole
  recompile, which would undo the newer action in a change about something else.
- The next recompile of `ci-diagnose` will still undo it. Left for the owner: take a newer
  `gh aw`, or have Dependabot leave that action alone.

## Tasks

1. The four agent workflows and their lock files. Test: `bin/agent-allowlists.test.sh`, which
   fails today for this file.

## Checks

- `bash bin/agent-allowlists.test.sh` passes, and the `test` workflow with it.

## Outcome

```
$ bash bin/agent-allowlists.test.sh | tail -1      # before
passed=31 failed=6
$ bash bin/agent-allowlists.test.sh | tail -1      # after
passed=37 failed=0
```

The agent workflows themselves were not run with the new list.

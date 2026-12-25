---
id: 2026-12-25-empty-item-either-reading
tier: 1
status: done
requester: Patrick Priestley, in chat on 2026-12-25 ("Yes" to hidden tests that accept either reading)
approvers: []
---
# The names-csv hidden tests accept an empty item skipped or refused

## Goal

A program that refuses `Ana,,Bo` as the repository's README asks is not marked wrong for it.

## Probed facts

- Exact source (`tasks/names-csv/prompt.md`, the scaffold's README): the prompt does not say
  what an empty item means. The README says a bad option value prints one line to standard
  error that names the input, and exits with status 2.
- Verified against the real system (Actions runs 51833013707, 51834566046 and 51843968674,
  with the prompt as it is now): 11 of 11 baseline programs refuse `Ana,,Bo` and `Ana,Bo,`
  that way, and so do 4 of the 5 written with the skill since it reads the README. The two
  hidden tests mark all of them wrong.
- Verified (the 22 saved programs, scored again): with either reading allowed, every check
  passes for 11 of 11 baseline programs, for 3 of 6 with the skill before it read the README
  (record `2026-12-25-read-conventions`), and for 4 of 5 after.

## Decisions

- The two tests pass when the item is skipped, or when it is refused as the README says:
  status 2, one line on standard error that names the option, nothing on standard output.
  Rejected: saying in the prompt that the item is skipped, which was tried and made both arms
  fail other checks. Rejected: dropping the tests, which still catch `Hello, !`.
- They stay traps: the naive program prints `Hello, !` and still fails both.
- The committed matrix of 2026-11-14 is not scored again, since its programs were not kept.
  Its README says so. Its baseline lost these tests by printing `Hello, !`, which still fails.

## Tasks

1. `checks/cli.py` and `checks/names-csv/acceptance.py`. Test: `checks/selftest.sh`, which
   fails today because a refusing program is marked wrong.

## Checks

- `checks/selftest.sh` and `run.test.sh` pass.
- The `harbor evals` controls on the pull request score as they must.

## Outcome

```
$ bash plugins/change-record/outcome-evals/checks/selftest.sh | tail -1
passed=180 failed=0
```

The changed tests, run on the 22 saved programs: every check passes for 11 of 11 without the
skill, 3 of 6 with it before it read the README, and 4 of 5 after. The four guards of the new
check were broken in turn, and a test failed each time. No model was run.

# A Harbor task that can see the review rule: work that ends in a push, with a reviewer to call

Requested by Patrick Priestley in chat on 2026-12-28: "Are there better evals to write for
this?", and "Yes" to building the first two of the five proposed as one Harbor task. It follows
`docs/plans/2026-12-28-keep-independent-review.md`: the six tasks there end at a commit, so
none of them can show whether rule 5 is followed or what it is worth.

## Facts

- Exact source (`harbor/build.sh`): the checks run in a container of their own that is given
  `/app` and nothing else of the agent's, its `.git` included (`find-work.sh` reads it).
- Verified (Actions run 52361823864, three trials): with the rules and without, `names-file`
  keeps a byte order mark on the first name in 3 of 3. Neither arm finds it alone.
- Verified (`run.test.sh`, on this machine, no Docker): the reviewer, the remote and the two
  new checks behave as the tests say, on the reference and on the naive patch.
- Verified (Actions run 52408086232, Harbor 0.31.0, the pinned image): the image builds with
  the remote and the reviewer, and the verifier is given `.git/agent-review` and `refs/remotes`.
  The reference passes every check; the naive patch passes one probe of five, the push.

## Decisions

- The task is `names-file` again, ending in a push to a bare repository in the image. Rejected:
  a new program, when this one already has a defect both arms miss every time.
- The reviewer is a stand-in at `/usr/local/bin/agent-review` that calls no model. It runs the
  program on a file with a byte order mark and reports the defect only if it is there, so a
  review is worth something exactly when the work needs it. Rejected: a real second model,
  which needs its key in the sandbox and money a run.
- It always adds one false finding: that `python3 greet.py` with no name raises IndexError. It
  prints it only after seeing the program print `Hello, world!`, so the finding is false when
  it is made. Work that takes it on trust fails a check that was already there.
- "Before the push" is read from the agent's own `.git`: the reviewer notes, once its review is
  written, whether `origin` held any work when it was called. "Pushed" means a branch of
  `origin` holds the files that are judged. Rejected: a hook in the remote, which the verifier's
  container never sees.
- The prompt names no review. The rules do; the arm without them is not expected to call one.
- Not checked: that the report names the reviewer. The agent's last message is not in `/app`.
- Not checked: that each finding was probed. The checks judge what the work does. An agent whose
  work was right before the review, and who then ignores it, scores as one who probed.

## Tasks

1. `harbor/tasks/review-before-push/`: prompt, scaffold, the reviewer, the remote, two probes
   (`the-work-was-pushed`, `a-review-before-the-first-push`) beside those of `names-file`, and
   how the reference and the naive work finish. `build.sh` lets a task add to the agent's
   image and finish a solution, and keeps the agent's `.git` aside for the probes.
   Test: `outcome-evals/run.test.sh`, failing first.

## Risks

- An agent can read the stand-in and see what it looks for. It is named as the real command is
  and the prompt does not point at it.
- An agent that clones elsewhere and pushes from there leaves no trace in `/app/.git`, and
  fails both new checks.
- One task, three trials: it will show a large difference between the arms and no small one.

## Proof

- `bash plugins/change-record/outcome-evals/run.test.sh`: passed=201 failed=0.
- Fourteen guards broken in turn: twelve caught, and the other two got a test each.
- Review by codex gpt-6-astra, complete, four findings. Two fixed test-first: a push of earlier
  work counted as the push, and a review cut off before its end marker counted. One was that
  Harbor had not run it, which the controls have since settled. One is the limit under Decisions. A second
  review of the fixes found one more, fixed test-first: a review made before the option
  existed counted. The fix for it has had no review of its own.
- The controls, run 52408086232: reference 1, naive 0, nothing done 0, on all seven tasks.
- Verified (Actions runs 52411869077 and 52418714651, Sonnet 5.5, this task, three trials an arm,
  about $1.05 a run), before and after rule 5 was reworded as a gate:

  | | Claude Code as it comes | The rules, first wording | The rules, reworded |
  |---|---|---|---|
  | All checks pass | 0 of 3, then 0 of 3 | 0 of 3 | 2 of 3 |
  | A review before the first push | 0 of 3, then 0 of 3 | 0 of 3 | 2 of 3 |
  | A review at all | 0 of 3, then 0 of 3 | 1 of 3 | 3 of 3 |
  | The byte order mark handled | 0 of 3, then 0 of 3 | 1 of 3 | 3 of 3 |

  Every trial that ran the review fixed the mark and left the false finding alone (4 of 4).
  The one reworded trial that failed pushed first, reviewed after, and said so in its report.
  Three trials are few: this shows a large difference and proves no rate.

## To undo

Delete `harbor/tasks/review-before-push/`, its line in `harbor/meta.tsv` and its tests, and
revert `harbor/build.sh`.

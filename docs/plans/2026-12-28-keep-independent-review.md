# The rules ask again for an independent review before a push

Requested by Patrick Priestley in chat on 2026-12-28: "we should keep the independent review".
The rules lost that rule when they were shortened on 2026-12-25 and 26. Since then a review was
named only in the `change` skill ("If a review runs there"), so an everyday change, or a project
with no pull requests, got none. On 2026-12-28, in a session on another project, the review found
five real defects that passing tests and mutation checks had missed.

## Facts

- Exact source (`git show 95aa5f2:AGENT-WORKFLOW.md`): the old rule 4, 96 words.
- Exact source (`evals/context.test.cjs`): the rules may be 480 words at most; they were 467.
- Exact source (`bin/agent-review`, its skill): it already refuses the caller's own kind and
  local models, ends a complete review with a marker and names the reviewer in its first line.
- Assumed, not run: the rule changes nothing in the Harbor and `claude plugin eval` numbers.

## Decisions

- One rule of 68 words, number 5, between the guards and "Ask first", so the order stays the
  order of the work. Rejected: the old 96 words, whose fallback chain and secret-file line
  are in the `agent-review` skill and in rule 6.
- The word limit goes from 480 to 540 (the rules are now 535). Rejected: cutting other rules
  to fit, which nobody asked for.
- "Pull request or not" is in the rule itself. Rejected: leaving it implied, since the gap
  it closes is exactly the project with no pull requests.
- The mutation rule (4) is untouched.

- Reworded the same day, after a first live run of the `review-before-push` task (Actions run
  52411869077, Sonnet 5.5, three trials with the rules): none had a review before the first
  push. One pushed and then reviewed; two ran none and said so in their reports. The rule now
  opens with the order, says to run the command first, and makes no reviewer a stop.
  Rejected: leaving "If no reviewer answers, say so", which two trials took as leave to skip.

## Tasks

1. `AGENT-WORKFLOW.md` gains rule 5; "Ask first" is 6 and "Commits" 7. The copy in
   `evals/wrong-finding-rules/prompt.md` follows.
   Test: `evals/context.test.cjs`, "a behaviour change is reviewed by another model family
   before it is pushed, pull request or not", failing first.
2. What contradicted it: the README called the review optional; the `change` skill and its
   `review-findings.md` reviewed only "if a review runs" on the pull request. Same test.
3. Rule numbers cited elsewhere: `.pr_agent.toml` (secret files, now rule 6),
   `red-check.yml` (red before green is rule 3; it said 2), `install.test.sh` (its made-up
   extra rule is 8).

## Not done

- `plugins/change-record/RULES.md` still has no review rule of its own; its rule 6 covers
  findings only. It does not contradict this one.
- The README says PR-Agent's `workflow-review` skill checks "the named reviewer". The skill has no
  such check. Left for a change of its own.
- `~/AGENT-WORKFLOW.md` on a machine changes when `install.sh` is rerun after the merge.

## To undo

`git revert` the pull request.

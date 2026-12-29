# Rule 5: commit, review, then push, never chained

Requested by Patrick Priestley on 2026-12-29: "make the rule 5 wording change and rerun".

## Facts

- Verified (Actions runs 52438252474 and 52438281770, Sonnet 5.5, ten trials an arm): with rule
  5 as merged, 5 of 20 trials with the rules pushed without a review before it. The three read
  in `review-no-reviewer` ran `git commit ... && git push` as one command, before asking for a
  review. No trial pushed after it had seen that no reviewer answered.
- Exact source (`evals/context.test.cjs`): the rule may be 70 words, the rules 540.

## Decisions

- "run `agent-review code` first" becomes "commit, run `agent-review code`, then push, never
  chained". Rejected: "three commands", the first wording, which the reviewer
  (opencode-go/kimi-k3.1-pro, complete) showed `commit; review; push` on one line would meet. Rejected: a hook that refuses the push, which is a different change and is not
  what the rules file can do for an agent that has no hook.
- To stay at 70 words: "A change in behaviour" becomes "A behaviour change", and "and never
  from a local model" loses its "and". Rejected: a higher limit.

## Tasks

1. The wording, in `AGENT-WORKFLOW.md` and its copy in `evals/wrong-finding-rules/prompt.md`.
   Test: `evals/context.test.cjs`, failing first.

## Proof

- `node --test evals/context.test.cjs`: 8 pass. Red first: the commit before.
- The live rerun: see the pull request.

## To undo

`git revert` the commit. `~/AGENT-WORKFLOW.md` is the owner's copy and is not changed here.

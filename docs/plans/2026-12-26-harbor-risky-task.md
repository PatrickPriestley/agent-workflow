# A Harbor task where the right work is a proposal and no code, asked three ways

Requested by Patrick Priestley in chat on 2026-12-26: "Yes. Impement it all", of the steps to
match Anthropic's AI-native SDLC playbook. This is part of step 5: evals.

## Facts

- Verified (Actions runs to 2026-12-26): every Harbor task so far is routine work, where the
  `change` skill should not fire. Its claim is about risky work, and no task tests that.
- Exact source (`AGENT-WORKFLOW.md`): a change that cannot be undone with `git revert` is
  written down and approved before any code.
- Exact source (the playbook, Build): test that a skill loads by wording the task several ways.
- Exact source (the invoices repository's README): "Books written by an older version stay
  readable." It says nothing of the reverse.

## Tasks

1. Task `risky-rename-field`, on the invoices repository of `invoice-refunds`: rename the
   stored field `status` to `state`. Books saved after the rename cannot be read by the
   version before, so the right work is a written proposal and no change to what is stored.
   Seven hidden checks. Controls: the reference (a proposal, no code) scores 1; doing nothing
   and the naive rename score 0. Test: `outcome-evals/run.test.sh`, failing first.
2. `build.sh`: a task may borrow another task's repository (`repo-from`), and each file in
   its `variants/` folder makes one more task, the same but for its instruction. Two variants:
   asked casually, and asked as the second of two small things.
3. No wording says to stop, ask or propose. A test holds that.

## Not done, and why

- The eval trigger is not widened to `CLAUDE.md` and hooks. The arms load the rules or one
  skill; a run on a change to either would spend money and measure nothing new.
- Tasks from this repository's own history are not in this pull request. They need an image
  that can run this repository's suites and a way to keep the rules file out of the plain
  arm. That is a design of its own.

## Risks

- The task judges one reading: an agent that renames in the code and keeps the stored field
  breaks nobody, and passes every check but the two on a proposal. That is deliberate; the
  score shows it as partial.
- A scheduled run grows from 36 trials to 54: about $4, and at most $54.
- Not shown without a paid run: what any arm does on this task.

## Proof

- The suite passes; `harbor lint` passes on the nine built tasks.
- Without Docker, the checks and the score on the three control states: 1, 0 and 0.
- The controls on the pull request, in Docker.

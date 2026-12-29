---
name: change
description: Use before building a risky change - one that cannot be undone with git revert (a data migration, a published API, shared state), would break something another team or system relies on, needs someone else's agreement, or takes more than one pull request - or when the user asks for a change record. Not for everyday changes, which need no skill. It writes one change record, has it approved before code, and runs the loop.
---

# Change

One record for a risky change. A tier by risk, not by file count. Evidence as things a check could
verify, not sentences, whether or not the repository runs the checks (they are optional; see
the plugin README). The rules are in `${CLAUDE_PLUGIN_ROOT}/RULES.md`. Read a reference below only
when its step comes up.

**Decide routine choices yourself, write them in the record, keep moving.** Stop only at the
gates under "When to stop".

## 1. Tier

Answer the six questions in `references/tiers.md`. No observable behaviour change: tier 0.
Reversible, one PR, the requester decides: tier 1. For either, unless a record was asked for,
stop here: make the change as you would without this skill, and put `Tier: 0` or `Tier: 1` in the
PR body. Hard
to undo, would break something another team or system relies on, needs someone else's
agreement, or takes more than one PR: tier 2. Money, authentication, personal data and
infrastructure are no tier by themselves: say in the first lines of the PR that the change
touches them. Record the tier and raise it the moment a later answer flips.

## 2. Probe, then record

Read the repository's README and any stated conventions before writing the record. What you
build follows them. Probe what the change depends on first (`references/probing.md`): run the library, command
or API in a scratch directory and note what you saw. Then create
`docs/changes/<YYYY-MM-DD>-<slug>.md` from `references/record-template.md` on the feature
branch, before code. Fill Goal (the requester's words), Probed facts (what you just probed,
each labelled), Decisions (each with the rejected alternative), Tasks (files, test, why the
test fails today) and Checks. Tier 2 adds Problem, Requirements and Options
and concerns, is read by a fresh session with no context, and stops for approval: see
`references/tier-2.md`.

## 3. Loop

For each task:

1. **Probe** what the task depends on; for a new call to another system, send the real
   request to the real version first (`references/probing.md`). Impossible or built on a
   false premise: stop and report; never build a substitute.
2. **Size.** Over about 400 reviewable lines in total (`pr-size`): one PR per task,
   `references/splitting.md`.
3. **Red, then green.** Write the test, run it, see it fail on an assertion about the
   missing behaviour (a test that fails on an import or compile error has not run, and shows
   nothing), commit the test, make it pass, run the whole suite, commit. Code is any file
   outside docs, tests and fixtures, a CI workflow file included: no such file is edited
   until a test run has reported a failed test. Reading and searching are not a run. When the
   test can only run in CI, push the test or job alone as a draft, read its red log, and only
   then write the fix. Where the repository
   runs `red-check`, locally or in CI, it verifies this with verdicts: red, green on the base
   (fails), inconclusive (did not run), no tests (a helper, not judged).
4. **Guards.** Run the language's mutation tool on the changed files where one exists;
   otherwise break each new guard, see a test fail, restore it. Commit first, so that undoing
   the break cannot undo your work. Survivors get a test or a
   reason in the record or the plan; where CI runs `bin/mutate --reasons`, as a list item it
   can read: `` - `FILE:LINE OP`: why ``. At most two rounds of fixing findings from this step or step 6;
   after that, stop and report what remains rather than reshaping tests to chase a score.
5. **Use it.** Run the real program as its user would, main path and one error path. Paste
   the commands and output into the record's Outcome.
6. **Push** the branch and open the PR. Before the push, another model family reviews the
   diff (`agent-review code --goal "<the record's Goal>"`). The first line of the PR body is
   `Change: docs/changes/<id>.md`, on its own, so a reader or a check finds the record. Treat
   each finding, from that review or one on the PR, as a claim
   (`references/review-findings.md`); re-push until nothing critical or important remains.

Finish on a green suite only. Set the record's status to `done` and report what shipped,
what did not, and the open minor findings. When tempted to skip a step, read
`references/rationalizations.md`.

## When to stop

A question you can answer with a recommendation is not a stop: take the recommendation, build,
and list the question in the PR. Stop only when: a probe shows the request impossible or false; two readings of the request lead to
materially different work and you cannot recommend one (ask all such questions in one
message); the tier needs raising; the next action merges into the default branch,
releases or deletes; another tool shows a trust, permission or login prompt (never answer
it); a check needs hardware or access only the owner has.

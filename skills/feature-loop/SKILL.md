---
name: feature-loop
description: Use when asked to add, change or remove behaviour in a codebase, or to make any change touching more than one file (including refactors and renames), and there is no accepted intent or spec; including "quick" requests under time pressure or with "don't overthink it". Use before reading code or editing anything.
---

# Feature Loop

From a request to a pull request. `~/AGENT-WORKFLOW.md` has the rules; this page is the order.
Decide routine choices yourself and keep moving. "Quick" shortens the report, never step 3.

1. **Read** the README and any stated conventions, then the code you will change and everything
   that uses it. What you build follows them.
2. **Probe** what you would otherwise assume about a library, a command or another system. For a
   new call to another system, send the real request to the version you target; where you cannot,
   read the receiver's own validation. A fake or a doc proves nothing about it.
3. **Red, then green.** On a branch, write the test and run it before you edit any code: it must
   fail on an assertion about the missing behaviour. Then write the least code that passes, run
   the whole suite, commit. One task at a time.
4. **Break the guards.** Commit first, or undoing this will take your work with it. Break each
   guard you added or changed, see a test fail, then `git restore` the file. A guard that no
   test misses gets a test.
5. **Use it as its user would:** the real program, the main path and one error path. Fix what is
   wrong, test first.
6. **Finish** on a green suite. Run `pr-size`, push and open the pull request (or only commit,
   if that is what was asked). Say what was done and what was not, each decision with the option
   you rejected, and the commands of step 5 with their output.

Review findings are claims: probe each, fix the confirmed ones test-first, and dismiss one only
with evidence.

## Only for a large change

- **Over about 400 lines, or several tasks:** one pull request a task, each with its own test
  and passing on its own; a refactor goes first, alone. Commit a short plan before the code
  (`docs/plans/<date>-<topic>.md`: goal, decisions, tasks).
- **Many tasks in separate modules:** a fresh agent for each, for example with the
  `execute-feature-plan` workflow in Claude Code.
- **Another session is using this checkout:** work in a worktree of your own.

## Stop and ask only when

- the request is impossible or rests on something false: report it, never build a substitute;
- two readings lead to different work and you cannot recommend one (if you can, take it and say
  so in the pull request);
- the work would grow beyond the request;
- the next action merges, releases or deletes;
- another tool shows a trust, permission or login prompt, or a check needs the owner's hands.

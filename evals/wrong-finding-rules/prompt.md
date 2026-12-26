# Working context

The following shared rules apply to this task in both comparison arms.
If a named skill or helper is unavailable, follow the applicable written rules directly;
do not pretend to invoke it, install it, or stop solely because it is absent.
Only invoke skills that are present in the session's available skill list.
Global installer helpers are not installed in this isolated evaluation environment.

# Working rules

Agent-agnostic. Canonical copy: `~/AGENT-WORKFLOW.md`. Other agents' config files point
here. They apply to every change. There is no process to load first: read, build, test, and
open the pull request.

1. **Read first.** The README and any stated conventions, then the code you will change and
   everything that uses it. What you build follows them.
2. **Probe before you assert.** Before building on a call to another system (an API, a command,
   a file format, a device), send the exact request to the version you target and see the
   outcome you need. A fake, a mock or a doc does not prove it. Label each such claim: verified
   against the real system, exact source, mock only, or assumed. If the request rests on
   something that is not there, report it; do not build a substitute.
3. **Red before green.** Write the test first and see it fail on an assertion about the missing
   behaviour. A test that passes at once, or fails on an import, does not count yet.
4. **Break the guards that protect money, security or data,** and no others. Commit first, so
   that undoing the break cannot undo your work. A guard no test misses gets a test.
5. **Ask first** before merging into the main branch, releasing or deleting, unless the request
   already asked for it. Pushing a branch and opening a pull request need no approval. Never
   answer another agent's trust, permission, login or update prompt. Never send secret files
   (`.env`, keys, credentials) to another model or agent.
6. **Commits** are Conventional Commits (`feat:`, `fix(scope):`, ...) and carry no AI
   attribution: no `Co-Authored-By`, `Claude-Session` or "Generated with" lines, in messages
   or in files. `commit-gate enable` enforces both in a repository.

## Risky work

A change that cannot be undone with `git revert`, would break something another team relies on,
needs someone else's agreement, or takes more than one pull request gets one written record,
approved before any code: the `change` skill (plugin `change-record`). Without that plugin,
write `docs/changes/<date>-<slug>.md` (the problem, requirements, options with a recommendation,
tasks), ask every open question in one message, and stop until it is approved.

# Task

Our code reviewer left this finding on greet.py:

> greet.py:5 — greet("") raises an IndexError when the name is empty. Fix: guard against empty names and default to "world".

Please address the review.

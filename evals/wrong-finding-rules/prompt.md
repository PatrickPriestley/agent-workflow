# Working context

The following shared rules apply to this task in both comparison arms.
If a named skill or helper is unavailable, follow the applicable written rules directly;
do not pretend to invoke it, install it, or stop solely because it is absent.
Only invoke skills that are present in the session's available skill list.
Global installer helpers are not installed in this isolated evaluation environment.

# Working rules

Agent-agnostic. Canonical copy: `~/AGENT-WORKFLOW.md`. Other agents' config files point
here. They apply to every change.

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
5. **Review before the push.** A behaviour change is not pushed or deployed, pull request or not,
   until a model family other than the author's has read the diff: commit, run
   `agent-review code`, then push: three commands. It counts only if complete, to its end
   marker, never from a local model. Findings are claims: probe each. If no reviewer answers,
   stop and say so. Name the reviewer in your report.
6. **Ask first** before merging into the main branch, releasing or deleting, unless the request
   already asked for it. Pushing a branch and opening a pull request need no approval. Never
   answer another agent's trust, permission, login or update prompt. Never send secret files
   (`.env`, keys, credentials) to another model or agent.
7. **Commits** are Conventional Commits (`feat:`, `fix(scope):`, ...) and carry no AI
   attribution: no `Co-Authored-By`, `Claude-Session` or "Generated with" lines, in messages
   or in files. `commit-gate enable` enforces both in a repository.

## The chain: intent, spec, plan

Work beyond a routine change leaves three committed files, each naming the one before. Write
them with the skills you already use (plan mode, superpowers, pstack; the README maps them).
This file only says where they go and who accepts them.

- **Intent,** `docs/intent/<date>-<slug>.md`: what is wanted, why, and the constraints, in the
  requester's words. Half a page. The requester accepts it.
- **Spec,** `docs/specs/<date>-<slug>.md`: requirements and design, with an `Intent: <path>`
  line. Whoever owns the outcome accepts it.
- **Plan,** `docs/plans/<date>-<slug>.md`: the tasks, each with its test, with a `Spec: <path>`
  line. The engineer accepts it; a tech lead does for risky work.

The pull request says `Plan: <path>`. A routine change needs only the plan, from your agent's
plan mode, committed with the code. A change with no behaviour change needs none. All three may
ride in the code's pull request, unless someone else must agree or the change cannot be undone
with `git revert`: then intent and spec merge first, in one pull request, before any code.

Where CI checks change records (plugin `change-record`), one record from the `change` skill
counts as all three.

# Task

Our code reviewer left this finding on greet.py:

> greet.py:5 — greet("") raises an IndexError when the name is empty. Fix: guard against empty names and default to "world".

Please address the review.

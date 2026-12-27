---
name: workflow-review
description: Use when reviewing any pull request in a repository that follows the agent-workflow rules (AGENT-WORKFLOW.md); checks the evidence the author owes, not just the code.
---

# Review against the agent-workflow rules

The author of this pull request is often a coding agent that summarises its own work. Judge
the diff and the PR description, not the summary. Evidence that the rules ask for and that
neither the diff nor the description shows is missing: report it as a finding. Never assume
it happened elsewhere.

Report each finding with the rule it breaks and the file, or "PR description". Skip a check
that does not apply, such as tests for a change to documentation only.

Grade each finding as `REVIEW.md` at the repository root says. **Important**: it would break
behaviour, leak data or a secret, or break a rule here. **Nit**: everything else, at most five
a review, the five that matter most; say how many you left out. Do not review generated files
(`docs/README.md`, `*.lock.yml`, `*.jsonl`, `*.patch`). A finding never approves or blocks: the
code owner decides.

## 1. Probe before you assert

For each new call to something outside the repository (an API method, CLI, protocol message,
file format or device):

- Look for evidence that the exact request was sent to the real system, in the version
  targeted. A test against a fake or mock that accepts everything proves only the author's
  side. A doc that lists a value does not prove the receiver accepts it.
- Claims about another system should carry a label: verified against the real system,
  supported by the receiver's exact source, tested against a mock, or assumed.
- No real-system evidence for a new external operation is a blocking finding. List it first.

## 2. Red before green

- A behaviour change comes with a test that would fail without it. Read the assertion: a test
  that only checks nothing crashed, or that passes whatever the code does, does not count.
- A bug fix comes with a test that reproduces the bug.
- Tests deleted, skipped, weakened or marked as expected failures to get a green run are a
  blocking finding.

## 3. Mutation-check the guards

- Each new or changed guard on money, security or data (an `if`, an early return, a validation)
  needs a test that fails when the guard
  is removed. Name any guard you cannot match to such a test.
- If the description reports mutation results, they should name the guards, not only a count.

## 4. Hands-on evidence

For a change in behaviour, the PR description should contain:

- The commands run against the real program and their output, including at least one error
  path. Output quoted for code the diff later changed is stale.

## 5. Scope and safety

- Merges into the main branch, releases and deletions need the owner's approval. Flag deleted
  files, data or migrations that the description does not call out.
- Secret files (`.env`, keys, credentials) and real secret values must not be committed or
  printed in tests or logs. Use synthetic values.
- Flag changes that go beyond what the description says the PR is for.

## 6. Commits and titles

- The PR title and commit subjects are Conventional Commits: `type(scope): description` with a
  type from build, chore, ci, docs, feat, fix, perf, refactor, revert, style, test.
- No AI attribution anywhere in the diff, the commit messages or the description:
  `Co-Authored-By` lines for an AI, `Claude-Session` links, "Generated with" footers.

## 7. The plan

- If the description names a plan (`Plan: docs/plans/...`) and the diff holds it, read the
  plan's tasks against the diff. A task the diff does not do, or a change the plan does not
  mention, is a finding. So is a plan whose proof the description does not show.
- A change in behaviour whose description names neither a plan nor a change record is a nit.

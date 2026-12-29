# Review

How a pull request in this repository is reviewed, by a person or by an agent. The agents'
own instructions repeat these terms, since they read the diff and not this file:
`pr-agent/skills/workflow-review` for PR-Agent and `.opencodereview/rule.json` for Open Code
Review. Change this file and those two together.

## 1. Bugs

Does the change do what it says, on the error paths too? Read each test's assertion: a test
that passes whatever the code does counts for nothing.

## 2. Security

Secret files and secret values, in the diff, the tests and the logs. Guards on money, security
or data with no test that fails when the guard is removed. Workflow permissions wider than the
job needs, and pull request code that runs with a secret.

## 3. The plan and the rules

The description names a plan (`Plan: docs/plans/...`), and for larger work the plan names a
spec and the spec an intent. Read them against the diff. What the plan says and the diff does
not do is a finding. So is what the diff does and the plan does not say. Then the rules in
`AGENT-WORKFLOW.md`: probed facts labelled, the failing test committed first, the evidence the
description owes.

## Important or Nit

- **Important**: it would break behaviour, leak data or a secret, or break a rule in
  `AGENT-WORKFLOW.md`. Say which, and where.
- **Nit**: everything else. At most five nits a review, the five that matter most. Say how
  many were left out.

## Not reviewed

Generated files: `docs/README.md`, `*.lock.yml`, results (`*.jsonl`) and patches (`*.patch`).
Review what generates them.

## What a review decides

Nothing. A finding never approves or blocks by itself. The code owner (`.github/CODEOWNERS`)
approves, and merges.

## Keeping this file honest

Each month, read the last month's findings: which were acted on, which were noise. Tune this
file and the agents' copies. A mistake found twice goes into `AGENT-WORKFLOW.md`, and an
incident becomes an eval (the `incident-to-eval` skill).

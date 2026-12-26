# Tiers

The agent proposes the tier from this checklist at the start of a change and writes it into
the PR body, or the record's frontmatter. The owner can override in either direction. Raise the tier the
moment a later answer flips; never lower it silently.

| Question | If yes |
|---|---|
| Does it change behaviour anyone can observe (output, API, data, timing)? | at least tier 1 |
| Can it be undone with `git revert` alone (no data migration, no external state, no published API)? | if no, tier 2 |
| Would it break something another team, system or external consumer relies on? Adding to it in a way they already allow for does not. | tier 2 |
| Does it touch authentication, money, personal data or infrastructure? | no tier by itself; the PR says so in its first lines |
| Does anyone other than the requester need to agree before it is built? | tier 2 |
| Will it take more than one pull request? | tier 2 |

Where the repository's own `docs/changes/README.md` asks for approval in more cases, that wins.

## Tier 0: trivial

No behaviour change, whatever the file count: a typo, a comment, formatting, a rename that a
compiler or the existing suite checks completely. No record. Commit hooks only. The PR body
says `Tier: 0`, so the reviewer sees the claim (and `record-check` passes, where a repository
runs it).

## Tier 1: routine

The default for feature work. The requester owns the decision, it fits in one PR, it reverts
cleanly. The agent builds and opens the PR: no gate before code, no record, and nothing more
from this skill. The PR body says `Tier: 1`, what was decided, and how it was tested. When a
record was asked for, write one and go through the loop; still no gate.

## Tier 2: agreed

Exactly one human gate: the record is approved before code. The approval is a PR that adds
the record to the default branch with `status: approved` and the approvers named. Then each
task goes through the loop, and each PR body carries `Change: docs/changes/<id>.md`. The convention
is that no code PR for a tier 2 record opens until its approval PR has merged, and that a
change of tier is its own record-only PR; the reviewer holds that convention, and where a
repository runs `record-check` in CI, it refuses a code PR whose record is not already at
tier 2 and approved on the base, or that lowers a tier the base recorded.

## Escalation mid-work

Triggers: scope grows beyond the request; a probe shows it would break another system or
team; the change turns out not to revert cleanly; two readings of the request lead to
different work. Stop, record the new tier and why, and ask the owner.

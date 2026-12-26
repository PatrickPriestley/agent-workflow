# Change records

One file for each change that needs one: every tier 2 change, and any other whose reasons someone
will ask about later. `YYYY-MM-DD-<slug>.md`, from `TEMPLATE.md`, created before the code and
finished when the last PR for it merges. A PR names its record in the body
(`Change: docs/changes/<id>.md`) or declares `Tier: 0` or `Tier: 1`; a repository may run
`record-check` in CI to enforce that.

## Tier

| Question | If yes |
|---|---|
| Does it change behaviour anyone can observe? | at least tier 1 |
| Can it be undone with `git revert` alone? | if no, tier 2 |
| Would it break something another team, system or external consumer relies on? | tier 2 |
| Does it touch authentication, money, personal data or infrastructure? | no tier by itself; the PR says so |
| Does anyone other than the requester need to agree before it is built? | tier 2 |
| Will it take more than one pull request? | tier 2 |

A repository that needs approval for more than this, by a compliance rule for example, adds its
rows here, and they win.

- **Tier 0:** no behaviour change. No record; the PR body says `Tier: 0`.
- **Tier 1:** the requester decides, one PR, reverts cleanly. No gate before code and no record;
  the PR body says `Tier: 1`, what was decided and how it was tested.
- **Tier 2:** the record (with Problem, Requirements, Options and concerns) is approved in a
  PR of its own before any code. Each code PR then names it.

## Status

`open` while being written or built; `approved` once the tier 2 approval PR merges; `done`
when the last PR merges and Outcome is filled; `abandoned` with a line in Outcome saying why.

---
id: 2026-12-20-shorter-records
tier: 2
status: approved
requester: Patrick Priestley
approvers: [Patrick Priestley]
---
# A tier 1 record lives in its pull request, and every record has a length limit

## Goal

A change record is written only where someone approves it or will look it up later. Tier 1
has no approval, so its record moves into the pull request body. Tier 2 keeps its file and
its approval PR. Both get a limit, and each fact is written in one section only.

Tier 2 because it changes a rule that `record-check` enforces wherever the plugin is
installed, and it takes more than one PR.

## Probed facts

- Probed (frontmatter `tier:` of `docs/changes/2026-*.md`): 27 records dated 2026-11-08 to
  2026-11-17. 19 are tier 1, 8 are tier 2.
- Probed (`wc -w`): tier 1 holds 31,771 words, median 1,404, largest 3,250. Tier 2 holds
  73,131 words, median 8,956, smallest 3,771, largest 15,222.
- Probed (words under each `## ` heading, tier 1 only): Outcome 42%, Decisions 21%, Probed
  facts 19%, everything else 18%.
- Probed (`plugins/change-record/bin/record-check`, lines 90 to 118): a record is found only
  as a file, named on a `Change:` line or as the one changed file under `docs/changes/`.
  With neither, the PR must declare `Tier: 0`.
- Probed (same file, lines 144 to 151): six sections are required at every tier. Nothing
  checks length.
- Probed (`.opencodereview/rule.json`, `exclude`): the automated reviewer skips
  `docs/changes/**`.
- Probed (`docs/changes/README.md`): tier 1 has "No gate before code".
- Probed (`git log --merges -3 origin/main`): a merge commit carries the PR title and not
  its body, so a PR body is not in git today.
- Probed (`skills/intent/SKILL.md`, line 100): the intent skill limits each section to six
  lines.
- Probed (`grep '^status: open\|^status: approved'`): five records are in flight today.
- Not probed: how many other repositories install the plugin.

## Problem

One maintainer's repository gained 104,902 words of change records in ten days. 31,771 of
them are tier 1, which nobody approves and which the automated reviewer is set to skip.
The smallest tier 2 record is 3,771 words, and a tier 2 record is the one document a person
must read before code starts.

## Requirements

- R1. A tier 1 PR that adds no file under `docs/changes/` passes `record-check` when its
  body has a `Tier: 1` line and the sections Goal, Probed facts, Decisions, Checks and
  Outcome. Check: a body with all five passes; a body missing one fails and names it.
- R2. A tier 1 PR that names a record file passes as it does today. Check: the existing
  `record-check.test.sh` cases pass unchanged.
- R3. `record-check` fails a record that is over a limit, in a file or in a body, and names
  the section and the count. Check: one case at each limit passes, one case over it fails.
- R4. A record whose id is dated before this change merges is not checked for length.
  Check: an over-limit record with an earlier date passes.
- R5. The template says in one line what each section holds, and `record-review` reports a
  fact that is stated in two sections. Check: `record-review.test.sh` finds that instruction
  in the prompt.
- R6. The `change` skill, `RULES.md`, both tier tables and the `record-before-code` eval
  describe a tier 1 record as part of the PR body. Check: the skill's evals pass.

## Options and concerns

- **A, recommended.** Tier 1 in the PR body, checked by `record-check`. A file only at
  tier 2. Limits at both tiers.
- **B.** Keep the tier 1 file and add only the limits. A smaller change, and still about
  two new files a day that nobody approves.
- **C.** No tier 1 record at all. This loses Probed facts and the real-use output, which
  the working rules rest on.

### C1: a PR body is not in git

A tier 1 record would exist only on GitHub. Failure case: the repository moves host, and
the reasons for every tier 1 change stay behind. Recommended: set the repository's default
merge message to the PR title and description, so the body lands in the merge commit.
Owner: Patrick Priestley. Resolved:

### C2: the limits themselves

No measurement fixes a number. Recommended, counted in words outside fenced blocks: tier 1
body 400 words; tier 2 file 2,000 words before Outcome; Outcome 300 words for each task;
40 fenced lines for each task, with longer output linked to its CI run. Failure case:
every tier 2 record written so far is over 2,000 words, so a change with four concerns may
not fit and its author cuts evidence to pass. Review the numbers after five records.
Owner: Patrick Priestley. Resolved:

### C3: tier 1 loses "record before code"

A PR body exists only after the branch is pushed, so nothing shows that the facts were
probed first. Failure case: an agent writes Probed facts after the code, to justify it.
Recommended: accept this at tier 1. `red-check` still proves the test came before the
code, and tier 2 keeps its gate. Owner: Patrick Priestley. Resolved:

### C4: the two numbers to watch

Time from record to approval can be read from git: the record's first commit to the merge
of its approval PR. Review hours for each merged PR cannot be read from this repository.
Recommended: no tooling in this change. Owner: Patrick Priestley. Resolved:

## Decisions

- `record-check` reads the body. Rejected: a second check, which is one more thing to wire
  into CI.
- Existing records stay as they are (R4). Rejected: shortening them, which rewrites history
  for no reader.
- Length is counted in words. Rejected: lines, which depend on where the author wraps.
- Tier 2 keeps its file and its approval PR unchanged.
- A tier 2 task still names its record with a `Change:` line (R2), so `dispatch` is
  untouched.

## Tasks

1. `record-check` accepts a tier 1 record in the PR body (R1, R2). Test:
   `plugins/change-record/bin/record-check.test.sh`.
2. `record-check` enforces the limits, with the date cut-off (R3, R4). Test: the same suite.
3. The template states what each section holds, and `record-review` reports a repeated
   fact (R5). Test: `plugins/change-record/bin/record-review.test.sh`.
4. The skill, `RULES.md`, the tier tables and the evals describe the tier 1 body record
   (R6). Test: the skill's evals and `checks.json`.

## Checks

- After task 4, the next five tier 1 PRs add no file under `docs/changes/` and pass
  `record-check`.
- `wc -w` on the next tier 2 record is under the limit agreed in C2.

## Review

`record-review` was run once and its reviewer session did not start (exit 1), so this
record has had no review. The approver is its first reader.

## Outcome


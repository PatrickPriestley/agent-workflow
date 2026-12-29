---
id: 2026-12-24-transcripts-plugin
tier: 2
status: approved
requester: Patrick Priestley, in chat on 2026-12-24 ("My primary goal is the transcript recording judgement and self improvement"; "Yes" to drafting this record; "Plan and create the new plugin and test that")
approvers: [Patrick Priestley, 2026-12-24]
plugin: plugins/change-record
tasks:
  - name: move
  - name: pack
    after: move
  - name: default-pack
    after: pack
  - name: intent-pack
    after: default-pack
  - name: tests-move
    after: move
---
# The transcript loop is its own plugin, and each skill supplies its graders as a pack

## Goal

Recording, judging and improving from session transcripts is the owner's primary goal. It
installs and runs without the change-record method, and it can grade a skill other than
`change`. The `change` skill becomes the first skill it grades, not the place it lives.

Tier 2 because it moves files that hooks, workflows and installed copies name by path, and
it takes more than one PR.

## Probed facts

All on `main` at `6e52e76`, 2026-12-24.

- Probed (`.claude-plugin/marketplace.json`): two plugins, `agent-workflow` and
  `change-record`. The loop has no entry of its own.
- Probed (`wc -l`): `plugins/change-record/bin/transcripts` is one script of 2,939 lines;
  `grade/` is 11 modules, 3,295 lines.
- Probed (`grep -c` for `docs/changes`, `record-check`, the step names, the judge questions
  and `Change:`): `grade/fields.py` 37 lines, `grade/labels.py` 12, `grade/propose.py` 12,
  `grade/judge.py` 7, `grade/report.py` 6, `bin/transcripts` 18. `claims`, `compare`,
  `measures`, `repeats`, `review` and `rubric` have 1 each, in a comment or a message.
- Probed (source): the steps are a list at `grade/fields.py:36`; the judge's questions at
  `grade/judge.py:27`; the step-to-eval-case table at `grade/propose.py:32`. The skill is
  taken to be `change-record:change` at `bin/transcripts:1717` and `2727` and
  `grade/report.py:326`.
- Probed (`store/schema.sql`, line 52): `scores` already has `skill` and `skill_blob`
  columns. No table names the `change` skill.
- Probed (`grade/labels/`): 25 label files, one line per step by name.
- Probed (`hooks/hooks.json`, `.claude/settings.json`): the plugin's hook runs
  `${CLAUDE_PLUGIN_ROOT}/bin/transcripts archive --scoped`; this repository's own hook runs
  `plugins/change-record/bin/transcripts archive` by path.
- Probed (`grep -rl`): the path is also named in `README.md` and in `.github/workflows/`
  `test.yml`, `agent-sessions.yml`, and the `ci-fix`, `ci-diagnose`, `verify` and
  `probe-plant` workflows (source and lock files).
- Probed (`bin/dispatch:231`): `dispatch` sets `AGENT_TRANSCRIPTS_PARENT` for its agents.
- Probed (`docs/changes/2026-11-17-skill-red-first-workflow.md`, line 109): one edit has
  been through the loop and was kept.
- Probed (`ls skills/`, `ls skills/intent`): the `agent-workflow` plugin has `intent`,
  `spec`, `plan`, `feature-loop`, `incident-to-eval` and `agent-review`. `intent` has a
  skill file and no eval cases.
- Verified against the real system (`claude plugin install change-record@agent-workflow`
  into an empty home, Claude Code 2.1.358, 2026-12-24): the installed copy is
  `~/.claude/plugins/cache/agent-workflow/change-record/0.1.0/` and holds that plugin's
  folder and nothing beside it. A path that leaves the folder does not exist there.
- Probed (`bin/agent-allowlists.test.sh`, `bin/agent-allowlists-sync`): every `*.test.sh`
  and `*.test.cjs` path is listed exactly in four generated lock workflows, and the test
  fails when a test file is not listed. Listing one needs `gh aw compile`.
- Probed (the drafting session, 2026-12-24): `gh aw` is not installed there and could not
  be (the extension download was refused, and the Go module proxy could not be reached to
  build v1.2.2 from source). So no test file can be moved or added from that session.
- Probed (the suites on `6e52e76`, same session): `transcripts` 369 passed, `-store` 440,
  `-grade` 224, `-compare` 148, `-judge` 468 (no `bwrap` there, so the boxed runs are
  passed over), all with 0 failed. `store/schema.test.sh` 167 passed and 1 failed before
  any change ("R4, R6: read back as the interface gives rows").
- Not probed: how many sessions, labels and proposals the store holds; which machines have
  `change-record` installed at user level.

## Problem

- The loop grades one skill. The steps, the judge's questions and the eval table are
  written into the grading code, and the skill's name is assumed in three places.
- It cannot be installed without the record method, nor the method without the capture
  hook: both are in one plugin.
- `transcripts propose` drafts nothing for a session that did not load `change`, so the
  owner's other skills (`intent`, `spec`, `plan`) cannot be improved by it.
- The loop reports pass rates and grader error. It does not report whether a merged edit
  raised a step's pass rate, so its own effect is not measured.

## Requirements

- R1. The marketplace lists a plugin `transcripts`. Installed alone it archives a session
  in scope; `change-record` installed alone archives nothing. Check: cases in
  `transcripts.test.sh` that run each plugin's own hook file from a copy of its folder.
- R2. Every `transcripts` command behaves as before from its new place. Check: the five
  `transcripts*.test.sh` suites and `schema.test.sh` pass with only paths changed.
- R3. A pack is a folder a skill's plugin ships: its steps and their graders, its judge
  questions, and its step-to-eval-case table. `grade`, `judge`, `sheet`, `accuracy`,
  `report`, `propose` and `compare` load the pack of the skill a session's index entry
  names. Check: a fixture session of a fixture skill is graded by its two-step fixture pack.
- R4. The `change` pack gives the same score rows as today, under the same grader ids, so
  stored scores and the 25 label files stay valid. Check: rows for the stored fixtures are
  byte-equal before and after.
- R5. A session whose skill has no pack gets counts and no verdicts: whether the skill
  loaded, failed and refused calls, and a person's turns after the first. Check: a fixture.
- R6. `intent` has a pack of at least two steps and one eval case per step. Check: its
  fixtures grade, and `compare --session ID --step STEP` names the case without `--run`.
- R7. The report gives, per skill: edits proposed, kept and merged, and each merged edit's
  step pass rate in the sessions before and after it. Check: a fixture folder with one
  kept proposal and sessions on both skill blobs.
- R8. The old paths work in a checkout for one release: `plugins/change-record/bin/transcripts`
  runs the new script, and `grade`, `probe` and the store's files are links to their new
  place. Check: the suites, which stay at the old paths, pass through them unchanged.

## Options and concerns

- A. Leave it in `change-record` and add packs there. Least work. Rejected: the install
  coupling stays, and the method's plugin keeps growing around a tool that is not its job.
- B. A second plugin in this repository (recommended). One marketplace, one CI, and the
  store's schema, the first pack and the eval cases still change together.
- C. A repository of its own. Rejected for now: nothing outside this repository uses the
  loop, and the split costs a second CI and release before a second user exists.

- C1: Stored scores and label files are keyed by step name and grader id. Renaming either
  orphans them. Owner: Patrick Priestley. Resolved:
- C2: A machine with only `change-record` installed stops capturing once its hook moves.
  An installed copy holds its own folder only (probed above), so no shim there can reach
  the new plugin. Owner: Patrick Priestley. Resolved:
- C3: Four approved records are still open on the same script (`codex-cursor-capture`,
  `session-quality`, `checkable-judges`, `readable-store`). A move under them conflicts.
  Owner: Patrick Priestley. Resolved:
- C4: `intent` has no eval cases, and `compare` keeps an edit only through one. The pack is
  not useful for improvement until a case exists. Owner: Patrick Priestley. Resolved:
- C5: The suites and four generated workflows name the test files by path, and the session
  building this cannot run `gh aw compile`. Moving the tests there would leave the suite
  red. Owner: Patrick Priestley. Resolved:

The drafting session's recommendation for each, which merging this record accepts:
C1 keep every name and id. C2 the hook leaves `change-record`; its README says to install
`transcripts`, and a machine with only `change-record` captures nothing until it does.
C3 no open pull request touches the script today (probed: #110 changes `record-check`,
#91 the agents' rules), so the move goes ahead; each of the four records is set to `done`
or finished by its own PR. C4 write the case as part of task 4. C5 the test files stay
where they are until task 5, which the owner runs on a machine with `gh aw`.

## Decisions

- The plugin is named `transcripts`, after its command. Rejected: `skill-loop`, which would
  rename a command the hooks and the README already use.
- Task 1 is a move and nothing else. Rejected: reshaping the script while moving it, which
  would make a behaviour change impossible to tell from a rename in review.
- The old paths are kept as links and the test files do not move in task 1. Rejected:
  moving the tests with the code, which needs four lock workflows recompiled (C5).
- A pack is found from the session, not from the plugin's own place: the pack beside the
  skill file the session's index entry names, then `AGENT_TRANSCRIPTS_PACKS`, then the packs
  in `--repo-dir`. Rejected: a path from the `transcripts` plugin to its neighbours, which
  an installed copy does not have.
- Changed while building task 2 (2026-12-24): a pack is not taken from the skill file's
  folder or from `--repo-dir`. A pack is code, and the grader runs with the read key, so a
  repository on the scope list could run code on the owner's machine by shipping a
  `pack.py`. Packs come from the plugins beside this one and from `AGENT_TRANSCRIPTS_PACKS`
  only. Rejected: a pack of data with no code, which cannot express a grader.
- A pack is Python: a module that gives the steps, a grader for each, the questions and the
  eval table. Rejected: a declarative pack of patterns, since the `change` graders are 807
  lines that read shell commands as the shell does and no pattern file can hold that.
- The second pack is `intent`. Rejected: the GHAS remediation skill, which runs in Cursor
  on an employer's repositories and waits on Cursor capture and a decision on that data.
- The 2,939-line script is not split by subcommand here. Rejected: doing it in this change,
  which would hide the move. It is a later tier 1 change.
- `compare` keeps `claude plugin eval` as its runner. Out of scope: another eval runner.
- Out of scope: outcome signals from GitHub, a stricter rule for keeping an edit, a weekly
  labelling list, and regrading on a new grader version. Each is its own record.

## Tasks

1. **Move.** `git mv` `bin/transcripts`, `grade/`, `probe/`, `hooks/` and the store's files
   to `plugins/transcripts/`; add the marketplace entry, a manifest and a README; leave
   links at the old paths (R8); the hook leaves `change-record` (C2). The test files and
   the workflows are not touched (C5). Test: cases in `transcripts.test.sh` that the
   `transcripts` plugin's own folder archives a scoped session through its hook file, and
   that `change-record`'s folder has no hook. They fail today because `plugins/transcripts`
   does not exist.
2. **Pack.** The pack interface (R3) and `plugins/change-record/pack/` holding today's
   steps, questions and eval table (R4). Test: the fixture skill's session is graded by its
   own two steps. It fails today because the steps come from `fields.STEPS` for every session.
3. **Default pack and the loop's own numbers.** R5 and R7. Test: a session of a skill with
   no pack gets counts and no `change` rows; the report has the edits section. Both fail
   today: the session is graded as `change`, and the report has no such section.
4. **Intent pack.** `skills/intent/pack/` and one eval case per step (R6). Test: its
   fixtures in `transcripts-grade.test.sh`. They fail today because no pack exists.
5. **Move the tests.** On a machine with `gh aw`: `git mv` the six test files beside the
   code, run `bin/agent-allowlists-sync`, change the paths in `test.yml`,
   `agent-sessions.yml`, `.claude/settings.json`, `.mutate-tests` and the root README, and
   remove the links. Test: `bin/agent-allowlists.test.sh`, which fails after the `git mv`
   until the sync has run.

## Checks

- Suites: the eleven commands under "Tests" in the plugin README, from their new paths.
- Real use, main path: in a scratch repository in scope, run one session that loads
  `intent`, then `transcripts grade` and `transcripts report`; the rows carry `intent`'s
  steps and the report has a section for the skill.
- Real use, error path: a pack whose table names a step with no grader. `grade` exits
  non-zero and names the pack and the step.
- A reviewer should attack: R4's byte equality; a machine with both plugins installed and
  this repository's own hook (one index entry, lines once, as today); the shim under
  `dispatch`'s worktrees.

## Review

No fresh-session review was run. This record was drafted in a chat session where `claude`
is not logged in, so `record-review` could not start. The approver is its first reader.

## Outcome

Task 1 (move) and the `grade` half of task 2, 2026-12-24. The rest of task 2 and tasks 3
to 5 not started.

- The suites after the move, at their old paths: `transcripts` `passed=381 failed=0`,
  `transcripts-store` `passed=440 failed=0`, `transcripts-grade` `228 passed, 0 failed`,
  `transcripts-judge` `468 passed, 0 failed` (no `bwrap` on that machine, so the boxed runs
  were passed over), `transcripts-compare` `148 passed, 0 failed`, `store/schema.test.sh`
  `passed=168 failed=0` with `TZ=UTC` (in `America/Toronto` one case fails, as it does on
  `6e52e76`: it compares a time printed in the machine's zone).
- Red first: the new cases failed on `6e52e76` (19 in `transcripts.test.sh`, 3 in
  `transcripts-grade.test.sh`), each because `plugins/transcripts` did not exist.
- Mutation check of the `record-check` lookup: without the checkout path 8 cases fail,
  without the installed path 1, without the refusal 1.
- Verified against the real system (Claude Code 2.1.358, an empty home):
  `claude plugin install transcripts@agent-workflow` left `README.md bin grade hooks probe
  store` and no link. The installed hook command, given a session in a repository on the
  scope list and then one off it, printed nothing, exited 0 both times and kept the first
  only. `transcripts grade --transcript` from the installed copy gave dispatch-1
  `red-first fail` and `change-line pass`, as before the move.
- Found by that install, and not as this record first said: installing `change-record`
  from a local checkout copies what the links point at, so its installed copy still holds
  the tool (2,951 lines, a regular file). It holds no `hooks` folder, so C2 stands.
- Not run: `claude plugin eval`, `judge`, `propose` and `compare` against a real model (the
  session was not signed in); `bin/agent-allowlists.test.sh` fails 6 cases on `6e52e76`
  already (`bin/docs-index.test.sh` is not in the lock workflows) and fails the same 6 here.

Task 2, first half (`grade` loads packs):

- `transcripts-grade.test.sh`: `251 passed, 0 failed` (228 before, 23 new). 14 of the new
  cases failed before the code; the rest are guards, each broken in turn below.
- R4: dispatch-1's seven rows through `plugins/change-record/pack` equal its rows from the
  built-in graders, but for `graded_at` (the suite's `samerows` case).
- Mutation check of `grade/packs.py`: a pack taken from the session's repository (2 cases
  fail), an undeclared step let through (2), `<plugin>:<skill>` not matched (7), the
  installed layout not searched (1).
- Not done in this half: `judge`, `sheet`, `accuracy`, `report`, `propose` and `compare`
  still read the change steps from `fields.STEPS`, and the graders' code is still in
  `grade/fields.py`; the pack reaches it through `ctx.fields`.

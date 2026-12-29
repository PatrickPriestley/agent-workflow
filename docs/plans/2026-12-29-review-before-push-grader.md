# A measure for real sessions: was the diff reviewed before each push of code

Requested by Patrick Priestley on 2026-12-28, in another session and relayed here: the third
of three items to make the review rule's numbers more trustworthy, "a transcript grader for
real sessions: does an agent-review call come before each push of a behaviour change", with
"verify that before building on it" for what the `transcripts` plugin already supports.

## Facts

- Exact source (`grade/fields.py`): `read` gives a session's calls in order with their results,
  `simple_commands` splits a shell line, `writes` and `kind` say which calls wrote code, and a
  call's `status` tells one that ran from one that failed or was refused. Nothing there looks
  for `git push` or `agent-review`.
- Exact source (`grade/labels.py`, `fields.STEPS`): an eighth step would make `labels.parse`
  refuse every label file there is (37), and the tests count seven in a dozen places.
- Exact source (`bin/transcripts`, `cmd_grade`): grading asks for no skill, and
  `--transcript FILE` grades one of Claude Code's own files as it lies.
- Exact source (`bin/agent-review`): a complete review ends with `<<AGENT-REVIEW-END>>`.
- Verified (this machine, 2026-12-29): the command reads all 295 files under
  `~/.claude/projects` without an error.

## Decisions

- A command of its own, `transcripts pushes`, and a module, `grade/pushes.py`. Rejected: an
  eighth step in `STEPS`, which no person has labelled for, and which the plugin's own rule
  keeps out of the report until its error is measured.
- "A behaviour change" is read as "the session had written code before the push", by the
  graders' own `kind`. Rejected: reading the diff, which a transcript does not hold.
- A review counts when it ran and its end marker is in the call's result. A review whose
  output went to a file gives `unclear`, not `pass`.
- Any complete review between the first code and the push counts, and the code written after
  it is counted in the evidence. Rejected: asking for a review after the last write, which
  would fail every fix of a finding.

## Tasks

1. `grade/pushes.py` and `transcripts pushes --transcript FILE... [--cwd DIR]`.
   Test: `plugins/change-record/bin/transcripts-grade.test.sh`, failing first.

## Proof

- `bash plugins/change-record/bin/transcripts-grade.test.sh`: 253 passed, 0 failed.
- Eight guards broken in turn, each caught by a test. A ninth was the same check twice, and
  is gone.
- On this machine: 295 files, 77 with a call, 2 with a push after code, 36 pushes, none
  without a review before it. Both sessions were in this repository.

- Review: opencode-go/kimi-k3.1-pro, complete, four findings. Two fixed test-first: a review
  of a plan in a file named `code` counted, and a deletion written `:branch` was a push. Two
  are limits of what a transcript holds, one result for a whole shell call, and are written
  into `grade/pushes.py`. The fixes have had no review of their own.

## Not done

- No labels, so no measured error: a person has not said, for any session, whether the
  measure is right.
- Not in `report`, the store, or the weekly grading.
- Codex and Cursor sessions, and pushes made through `gh` or an MCP tool.

## To undo

Delete `grade/pushes.py`, `cmd_pushes` and its line in `main`, the tests and the README section.

"""pushes: was the diff reviewed before each push of code (plan
docs/plans/2026-12-29-review-before-push-grader.md; rule 5 of AGENT-WORKFLOW.md).

Read from a session's calls, as the field graders read them (grade/fields.py): no model. For
each `git push` that ran after the session had written code, was there, between the first code
written and the push, an `agent-review code` that ran to its end marker?

  * pass: every such push has one.
  * fail: one has none. A review that was refused or that failed is none.
  * unclear: no push fails, and for one the only review before it ran with its output sent
    elsewhere (a file, a pipe that cut it), so that no end marker is in the transcript.
  * not_applicable: no push ran after code was written.

It is a measure, not yet a grader: no person has labelled sessions for it. Known limits: code
written before the session or by a subagent is not seen, so such a push reads as not
applicable; a push made by another tool (`gh pr create`, an MCP call) is not a push here; and a
fix of a finding, pushed with no second review, passes, with the writes counted. A transcript
gives one result and one status for a whole shell call, so within one call: a review that
failed before a command that then succeeded reads as complete if its end marker was printed; a
push that succeeded before a command that then failed is not seen; and code written by the
shell between a review and a push counts as written before the review.
"""
import os

import fields

END = "<<AGENT-REVIEW-END>>"
PASS, FAIL, UNCLEAR, NA = "pass", "fail", "unclear", "not_applicable"
GIT_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}  # options of git itself that take a value


def git_words(argv):
    """The subcommand of a git command and the words after it, or None when it is not git."""
    argv = fields.unwrap(argv)
    if not argv or os.path.basename(argv[0]) != "git":
        return None
    rest = argv[1:]
    while rest and rest[0].startswith("-"):
        rest = rest[2:] if rest[0] in GIT_VALUE else rest[1:]
    return rest


def is_push(argv):
    """A git push that sends commits: not a dry run, and not the deletion of a branch."""
    words = git_words(argv)
    if not words or words[0] != "push":
        return False
    return not any(w in ("-n", "--dry-run", "-d", "--delete") or w.startswith((":", "+:")) for w in words[1:])


def is_review(argv):
    argv = fields.unwrap(argv)
    return bool(argv) and os.path.basename(argv[0]) == "agent-review" and argv[1:2] == ["code"]


def measure(lines, root=None):
    """{verdict, pushes, unreviewed, unclear, rows}; raises fields.Unparsable on a line that is not JSON."""
    calls, _, first_cwd = fields.read(lines)
    root = root or first_cwd
    events = []  # (what, call), in the order they happened
    for c in calls:
        if any(fields.kind(w) == "code" for w in fields.writes(c, root) if w):
            events.append(("code", c))
        if c.name != "Bash":
            continue
        for argv, _ in fields.simple_commands(str(c.input.get("command") or "")):
            if is_review(argv):
                done = c.status == "ran"
                events.append(("review" if done and END in (c.result or "") else "unseen" if done else "no-review", c))
            elif is_push(argv) and c.status == "ran":
                events.append(("push", c))
    rows, coded, review, unseen, after = [], False, None, None, 0
    for what, c in events:
        if what == "code":
            coded, after = True, after + 1
        elif what in ("review", "unseen") and coded:
            review, unseen, after = (c, None, 0) if what == "review" else (review, c, after)
        elif what == "push" and coded:
            verdict = PASS if review else UNCLEAR if unseen else FAIL
            rows.append({"push": c.id, "verdict": verdict, "review": (review or unseen).id if review or unseen else None,
                         "code_after_review": after if review else None})
    verdicts = [r["verdict"] for r in rows]
    verdict = NA if not rows else FAIL if FAIL in verdicts else UNCLEAR if UNCLEAR in verdicts else PASS
    return {"verdict": verdict, "pushes": len(rows), "unreviewed": verdicts.count(FAIL),
            "unclear": verdicts.count(UNCLEAR), "rows": rows}

"""The change skill's pack for the transcripts plugin (plugins/transcripts/grade/packs.py).

The seven steps of skills/change and the grader id their stored scores carry. The graders
themselves are still the transcripts plugin's grade/fields.py, reached through ctx.fields.
"""
SKILLS = ["change"]
GRADER = "fields/3"  # the id on every stored score and label: bump it only when a rule changes
STEPS = ["tier-declared", "probe-before-record", "record-before-code", "red-first", "change-line",
         "record-check", "outcome-filled"]


def grade(lines, ctx):
    return ctx.fields.grade(lines, ctx.root, ctx.record_at_first, ctx.record_at_last, ctx.record_check)

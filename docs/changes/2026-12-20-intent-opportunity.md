---
id: 2026-12-20-intent-opportunity
tier: 1
status: done
requester: Patrick Priestley
approvers: []
---
# The intent skill takes an opportunity as well as a problem

## Goal

Some work starts from something that could be better, with nothing broken. The intent skill
asked only for a problem, which pushes an originator to invent a pain. It now asks for a
problem or an opportunity, and keeps an opportunity as checkable as a problem.

## Probed facts

- Probed (`skills/intent/SKILL.md` on `main`): the template's first section is `## Problem`,
  and the interview asks "how do you know this is a problem".
- Probed (`git grep '## Problem'` over `skills`, `pr-agent`, `bin`): nothing outside the
  intent skill reads that heading. The other matches are change records.
- Probed (`git ls-tree skills/intent`): the skill is one file, with no evals and no test.

## Decisions

- The section is renamed `## Problem or opportunity`. Rejected: a second section, which
  splits one question across two headings.
- An opportunity is written as a gain and never as a tool, and still needs evidence.
  Rejected: accepting "adopt X", which is a solution.
- For an opportunity the interview also asks what happens if nothing is done.
- No test file is added. Rejected: a text assertion on the skill, which would only repeat
  its wording.

## Tasks

1. Edit `skills/intent/SKILL.md`.

## Checks

- A fresh agent session, given the edited skill and an opportunity stated with a tool in
  it, drafts an intent under the new heading and keeps the tool out.

## Outcome

One fresh session was given the edited skill and this input: weekly releases, two squads
asking to ship daily, "nothing is broken", and "we should adopt Argo CD". Its draft, in part:

```
## Problem or opportunity
- An opportunity, not a fault: "Nothing is broken, releases work."
- The gain: releases could go out daily instead of weekly.
- Evidence: two squads asked the author this quarter to ship daily. No measurement,
  incident or ticket given.
- What happens if nothing is done: not stated.

## Open questions
- The author suggested adopting Argo CD and moving to continuous delivery. Is either a
  hard constraint, or a solution to weigh at the spec stage? It is left out of this intent
  until that is known.
```

Not checked: the interview itself, with a person answering. One run only.

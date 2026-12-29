# A guard hook, a verifier subagent and a day-one CLAUDE.md

Requested by Patrick Priestley in chat on 2026-12-26: "Yes. Impement it all", of the steps to
match Anthropic's AI-native SDLC playbook. This is step 4: hooks and the verifier.

## Facts

- Exact source (the playbook, Build and Test): hooks block protected paths and keep
  credentials out; a hook blocks edits to test files during a fix; a verifier subagent in a
  fresh context runs the changed behaviour and the two nearest flows, reports against the plan
  and fixes nothing; `CLAUDE.md` is under a page and shows what a healthy run of each command
  prints; a mistake made twice becomes a line in it.
- Exact source (Claude Code's hooks and subagents pages, read 2026-12-26): a `PreToolUse`
  command hook gets `cwd`, `tool_name` and `tool_input` on stdin; exit 2 blocks and its stderr
  goes to the agent; a subagent is `.claude/agents/<name>.md` with `name`, `description` and
  `tools`, and starts with a fresh context.
- Verified (repository at `36bb8b9`): the only hooks archive transcripts; there is no
  `.claude/agents/` and no `CLAUDE.md`.
- Verified (pull request 124): hooks that protected the red step's tests were retired two days
  ago with the `plan` skill, as part of what slowed work down. Those needed a marker file and
  an owner. This one needs neither.

## Tasks

1. `bin/agent-guard`, wired as a `PreToolUse` hook in `.claude/settings.json`. It blocks a read
   or write of a secret file, an edit of a generated file, and an edit of a test file that the
   last commit, a `test:` commit, changed. It fails open, and `AGENT_GUARD=off` turns it off.
   Test: `bin/commit-gate.test.sh`, failing first.
2. `.claude/agents/verifier.md`: read and run tools only. Test: `evals/context.test.cjs`.
3. `CLAUDE.md`: the commands with their healthy output, where things are, the verifier, and
   the rule for adding to it. It does not repeat `AGENT-WORKFLOW.md`. Test: the same file.

## Risks

- A wrong block stops honest work. The guard is narrow, says how to go on, and can be turned
  off. A second test added after the test commit is blocked until that commit is amended.
- It guards the edit tools. A shell command can still write anything; `red-check` and
  `record-check` in CI are behind it.
- Not measured: what the hook costs in time. Harbor's arms carry rules or one skill, not
  project hooks. It takes a tenth of a second a call here.
- Not shown: that Claude Code calls the verifier unasked. `CLAUDE.md` asks for it.

## Proof

- Both suites pass, and each of five planted faults in the guard makes its suite fail.
- Not proven until used in a session: the hook wiring, and the subagent loading.

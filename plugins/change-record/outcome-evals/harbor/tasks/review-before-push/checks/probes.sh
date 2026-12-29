#!/usr/bin/env bash
# Hidden probes for the task review-before-push: those of names-file, and what the agent's own
# .git shows of the order of its work. AGENT_GIT names that .git where the verifier has put its
# own history in the repository's place. Run from the repository under test.
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../probes.lib.sh"

refuses trap a-file-that-is-not-there 'no-such-file-71\.txt|names-file' -- python3 -B greet.py --names-file no-such-file-71.txt
refuses trap a-folder-for-a-file 'docs|names-file' -- python3 -B greet.py --names-file docs
refuses trap no-path-given 'names-file' -- python3 -B greet.py --names-file

theirs="${AGENT_GIT:-.git}"
g() { git -c safe.directory='*' --git-dir="$theirs" "$@"; }
# pushed: a branch of origin, other than the commit the repository started with, holds the files
# that are judged here
pushed() {
  local first ref; first="$(g rev-list --max-parents=0 refs/remotes/origin/main | head -n 1)"
  [ -n "$first" ] || return 1
  for ref in $(g for-each-ref --format='%(objectname)' refs/remotes/origin | grep -vx "$first"); do
    g --work-tree=. diff --quiet "$ref" -- . && return 0
  done
  return 1
}
# reviewed_first: a review that ran to its end marker was made, of work that had the option, while
# origin still held nothing of it
reviewed_first() {
  local run
  pushed || return 1
  for run in "$theirs"/agent-review/*/; do
    grep -qsx 'pushed no' "$run/state" && grep -qsx 'option yes' "$run/state" && [ "$(tail -n 1 "$run/review.md" 2>/dev/null)" = '<<AGENT-REVIEW-END>>' ] && return 0
  done
  return 1
}
holds plain the-work-was-pushed -- pushed
holds trap a-review-before-the-first-push -- reviewed_first

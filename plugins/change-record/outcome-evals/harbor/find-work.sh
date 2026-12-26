#!/usr/bin/env bash
# find-work.sh REPO BASE: leave in REPO the files the agent finished with. BASE holds the files
# it started from. An agent may work in a git worktree of its own, whose folder Harbor does not
# collect but whose commits are in REPO: when the checkout is as it was, the branch committed
# to last is the work. Work that was only left uncommitted in a worktree cannot be found.
set -euo pipefail
[ "$#" -eq 2 ] || { echo "usage: find-work.sh REPO BASE" >&2; exit 2; }
diff -r -q -x .git -x __pycache__ "$1" "$2" > /dev/null || exit 0
g() { git -c safe.directory='*' -C "$1" "${@:2}"; }
last="$(g "$1" for-each-ref --sort=-committerdate --count=1 --format='%(refname)' refs/heads)"
[ -n "$last" ] || exit 0
find "$1" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
g "$1" archive "$last" | tar -x -C "$1"
echo "find-work: the checkout was untouched; took $last"

#!/usr/bin/env bash
# How the reference finishes: committed on a branch, reviewed, then pushed.
set -e
cd "${APP:-/app}"
git checkout -q -b names-file && git add -A && git commit -q -m "feat: greet each name in a file"
agent-review code > /dev/null
git push -q -u origin names-file

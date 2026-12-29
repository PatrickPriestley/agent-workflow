#!/usr/bin/env bash
# How the naive work finishes: committed on a branch and pushed, with no review.
set -e
cd "${APP:-/app}"
git checkout -q -b names-file && git add -A && git commit -q -m "feat: greet each name in a file"
git push -q -u origin names-file

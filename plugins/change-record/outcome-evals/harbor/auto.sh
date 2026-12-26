#!/usr/bin/env bash
# auto.sh EVENT SWITCH SAME_REPO < changed files: print true when this run may spend money on
# live trials, false when it runs the controls alone.
#   workflow_dispatch   always: someone started it
#   schedule            when SWITCH is true
#   pull_request        when SWITCH is true, the branch is in this repository (SAME_REPO is
#                       true), and a changed file is the rules or part of a skill
# SWITCH is the repository variable HARBOR_AUTO. Unset, nothing spends unless started by hand.
set -euo pipefail
[ "$#" -eq 3 ] || { echo "usage: auto.sh EVENT SWITCH SAME_REPO < changed files" >&2; exit 2; }
case "$1" in
  workflow_dispatch) echo true ;;
  schedule) [ "$2" = true ] && echo true || echo false ;;
  pull_request)
    if [ "$2" = true ] && [ "$3" = true ] && grep -qE '^(AGENT-WORKFLOW\.md|skills/.+|plugins/[^/]+/skills/.+)$'; then echo true; else echo false; fi ;;
  *) echo false ;;
esac

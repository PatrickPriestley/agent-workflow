#!/usr/bin/env bash
# controls.sh BUILD JOBS: run the three controls on what build.sh wrote to BUILD, with no
# model and no key. The reference patches must score 1; an agent that does nothing (nop) and
# the naive patches must score 0. Needs harbor on PATH and Docker running.
set -euo pipefail
[ "$#" -eq 2 ] || { echo "usage: controls.sh BUILD JOBS" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export HARBOR_TELEMETRY=off
harbor run -p "$1/tasks" -a oracle -n 2 -o "$2" --job-name oracle --yes --quiet
harbor run -p "$1/tasks" -a nop -n 2 -o "$2" --job-name nop --yes --quiet
harbor run -p "$1/naive" -a oracle -n 2 -o "$2" --job-name naive --yes --quiet
python3 -B "$here/report.py" controls "$2" "$(find "$1/tasks" -mindepth 1 -maxdepth 1 -type d | wc -l)"

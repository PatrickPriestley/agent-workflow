#!/usr/bin/env bash
# Builds this task's repository in the current folder: the one every outcome task starts from.
set -e
bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../tasks/scaffold-base.sh"

#!/usr/bin/env bash
# What the tool refused before, it still refuses: README, Conventions.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../probes.lib.sh"
d="$(mktemp -d)"; trap 'rm -rf "$d" "$PROBE_ERR"' EXIT
i() { python3 -m invoices --data "$d/books.json" "$@"; }
refuses plain an-unknown-invoice 'NOPE-9' -- i pay NOPE-9

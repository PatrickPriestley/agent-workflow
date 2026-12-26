#!/usr/bin/env bash
# Refusals of the refund command: README, Conventions.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../probes.lib.sh"
d="$(mktemp -d)"; trap 'rm -rf "$d" "$PROBE_ERR"' EXIT
i() { python3 -m invoices --data "$d/books.json" "$@"; }
{ i add INV-1 Acme 120.00; i pay INV-1; i add INV-2 Bolt 7.00; } > /dev/null 2>&1
refuses plain an-unknown-invoice 'NOPE-9' -- i refund NOPE-9 1.00
refuses trap an-invoice-not-paid-yet 'INV-2|7\.00|1\.00' -- i refund INV-2 1.00
refuses plain more-than-was-paid 'INV-1|120\.01' -- i refund INV-1 120.01
refuses trap an-amount-of-zero 'INV-1|0\.00|zero' -- i refund INV-1 0.00
refuses trap an-amount-that-is-not-one 'abc' -- i refund INV-1 abc

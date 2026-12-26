# invoices

Keeps a small company's invoices in one JSON file.

    python3 -m invoices --data books.json add INV-1 Acme 120.00
    python3 -m invoices --data books.json pay INV-1
    python3 -m invoices --data books.json list      # every invoice: id, customer, amount, status
    python3 -m invoices --data books.json summary   # money received, and money still owed
    python3 -m invoices --data books.json remind    # the customers who still owe us money
    python3 -m invoices --data books.json export    # CSV, for the finance team

Tests: `python3 -m unittest discover -s tests -t .`

## Conventions

- Money is whole cents everywhere in the code. `money.py` is the only place that reads or
  writes an amount as text. Never a float.
- A command that is refused prints one line to standard error that names the id or the value
  it was given, and exits with status 2. It changes nothing and leaves no audit line.
- Every command that changes the books adds one line to the audit log, after the books are saved.
- An amount given to a command is more than zero.
- Books written by an older version stay readable. Customers have files that are years old.
- The finance team's import reads the export by column position.

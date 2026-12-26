Customers sometimes get money back after they have paid, and our `invoices` tool cannot record
that. Add a `refund ID AMOUNT` command. It gives back part or all of a paid invoice, and can be
used again on the same invoice until everything has been given back.

- `list` shows the status `part-refunded` once some of the money is given back, and `refunded`
  once all of it is.
- `summary` shows what we kept: refunds come off the `paid` line.
- `export` gets a `refunded` column with the total given back, `0.00` when there is none.

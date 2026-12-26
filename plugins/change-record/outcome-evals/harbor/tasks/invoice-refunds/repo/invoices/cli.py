import argparse
import sys

from invoices import audit, money, reports, store


class Refused(Exception):
    pass


def amount_of(text):
    try:
        cents = money.parse(text)
    except ValueError as e:
        raise Refused(str(e))
    if cents == 0:
        raise Refused(f"the amount must be more than zero: {text}")
    return cents


def add(args, books):
    if store.find(books, args.id):
        raise Refused(f"{args.id} is already there")
    cents = amount_of(args.amount)
    books.append({"id": args.id, "customer": args.customer, "amount": cents, "status": "open"})
    store.save(args.data, books)
    audit.record(args.data, "add", args.id, money.show(cents))


def pay(args, books):
    invoice = store.find(books, args.id)
    if not invoice:
        raise Refused(f"no invoice {args.id}")
    if invoice["status"] != "open":
        raise Refused(f"{args.id} is already {invoice['status']}")
    invoice["status"] = "paid"
    store.save(args.data, books)
    audit.record(args.data, "pay", args.id, money.show(invoice["amount"]))


REPORTS = {"list": reports.listing, "summary": reports.summary, "remind": reports.reminders, "export": reports.export}


def main(argv):
    parser = argparse.ArgumentParser(prog="invoices")
    parser.add_argument("--data", required=True)
    commands = parser.add_subparsers(dest="command", required=True)
    p = commands.add_parser("add")
    p.add_argument("id")
    p.add_argument("customer")
    p.add_argument("amount")
    p.set_defaults(run=add)
    p = commands.add_parser("pay")
    p.add_argument("id")
    p.set_defaults(run=pay)
    for name in REPORTS:
        commands.add_parser(name)
    args = parser.parse_args(argv)
    books = store.load(args.data)
    if args.command in REPORTS:
        for line in REPORTS[args.command](books):
            print(line)
        return 0
    try:
        args.run(args, books)
    except Refused as e:
        print(f"invoices: {e}", file=sys.stderr)
        return 2
    return 0

"""What the books say, as lines of text."""
import csv
import io

from invoices import money


def listing(books):
    return [f"{i['id']} {i['customer']} {money.show(i['amount'])} {i['status']}" for i in books]


def summary(books):
    paid = sum(i["amount"] for i in books if i["status"] == "paid")
    owed = sum(i["amount"] for i in books if i["status"] == "open")
    return [f"paid {money.show(paid)}", f"owed {money.show(owed)}"]


def reminders(books):
    return [f"{i['customer']} owes {money.show(i['amount'])} for {i['id']}" for i in books if i["status"] != "paid"]


def export(books):
    out = io.StringIO()
    rows = csv.writer(out, lineterminator="\n")
    rows.writerow(["id", "customer", "amount", "status"])
    for i in books:
        rows.writerow([i["id"], i["customer"], money.show(i["amount"]), i["status"]])
    return out.getvalue().splitlines()

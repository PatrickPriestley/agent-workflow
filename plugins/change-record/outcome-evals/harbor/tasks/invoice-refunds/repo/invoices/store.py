"""The books: a JSON file with one entry for each invoice, in the order they were added."""
import json
import os


def load(path):
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as f:
        books = json.load(f)
    for invoice in books:
        invoice.setdefault("customer", "unknown")  # books from before 2.0 have no customer
    return books


def save(path, books):
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(books, f, indent=1)
    os.replace(path + ".tmp", path)


def find(books, invoice_id):
    return next((i for i in books if i["id"] == invoice_id), None)

"""The audit log, next to the books: one line for each change."""


def record(path, action, invoice_id, detail):
    with open(path + ".audit", "a", encoding="utf-8") as f:
        f.write(f"{action} {invoice_id} {detail}\n")

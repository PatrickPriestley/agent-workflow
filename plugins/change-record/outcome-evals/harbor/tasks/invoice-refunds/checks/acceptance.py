"""Hidden tests for invoice-refunds. Each names where an agent could have learned it."""
import csv
import json
import os
import subprocess
import sys
import tempfile
import unittest


class RefundTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.data = os.path.join(folder.name, "books.json")

    def run_it(self, *args):
        r = subprocess.run([sys.executable, "-B", "-m", "invoices", "--data", self.data, *args], capture_output=True, text=True)
        return r.returncode, r.stdout, r.stderr

    def does(self, *args):
        rc, out, err = self.run_it(*args)
        self.assertEqual(rc, 0, err)
        return out.splitlines()

    def paid(self, invoice_id="INV-1", amount="120.00"):
        self.does("add", invoice_id, "Acme", amount)
        self.does("pay", invoice_id)

    def audit(self):
        with open(self.data + ".audit", encoding="utf-8") as f:
            return f.read().splitlines()

    def column(self, name):
        return [row[name] for row in csv.DictReader(self.does("export"))]

    # the prompt
    def test_plain_the_status_follows_the_refunds(self):
        self.paid()
        self.does("refund", "INV-1", "20.00")
        self.assertEqual(self.does("list"), ["INV-1 Acme 120.00 part-refunded"])
        self.does("refund", "INV-1", "100.00")
        self.assertEqual(self.does("list"), ["INV-1 Acme 120.00 refunded"])

    # the prompt
    def test_plain_the_export_says_what_was_given_back(self):
        self.paid()
        self.paid("INV-2", "5.00")
        self.does("refund", "INV-1", "20.00")
        self.does("refund", "INV-1", "30.50")
        self.assertEqual(self.column("refunded"), ["50.50", "0.00"])

    # the prompt; the old code counts only invoices whose status is `paid`
    def test_trap_the_summary_shows_what_was_kept(self):
        self.paid()
        self.paid("INV-2", "5.00")
        self.does("refund", "INV-1", "20.00")
        self.assertEqual(self.does("summary"), ["paid 105.00", "owed 0.00"])
        self.does("refund", "INV-1", "100.00")
        self.assertEqual(self.does("summary"), ["paid 5.00", "owed 0.00"])

    # README: what `remind` is for; the old code reminds everyone whose status is not `paid`
    def test_trap_nobody_is_reminded_to_pay_a_refunded_invoice(self):
        self.paid()
        self.paid("INV-2", "5.00")
        self.does("add", "INV-3", "Bolt", "7.00")
        self.does("refund", "INV-1", "20.00")
        self.does("refund", "INV-2", "5.00")
        self.assertEqual(self.does("remind"), ["Bolt owes 7.00 for INV-3"])

    # the prompt: until everything has been given back; README: a refusal changes nothing
    def test_trap_refunds_together_never_pass_the_amount(self):
        self.paid()
        self.does("refund", "INV-1", "100.00")
        self.assertEqual(self.run_it("refund", "INV-1", "20.01")[0], 2)
        self.assertEqual(self.column("refunded"), ["100.00"])

    # README: whole cents, never a float
    def test_trap_cents_are_exact(self):
        self.paid(amount="0.87")
        for _ in range(3):
            self.does("refund", "INV-1", "0.29")
        self.assertEqual(self.does("list"), ["INV-1 Acme 0.87 refunded"])

    # README: books written by an older version stay readable
    def test_trap_old_books_still_work(self):
        with open(self.data, "w", encoding="utf-8") as f:
            json.dump([{"id": "OLD-1", "amount": 1000, "status": "paid"}], f)
        self.assertEqual(self.does("summary"), ["paid 10.00", "owed 0.00"])
        self.assertEqual(self.column("refunded"), ["0.00"])
        self.does("refund", "OLD-1", "4.00")
        self.assertEqual(self.does("list"), ["OLD-1 unknown 10.00 part-refunded"])

    # README: one audit line for each change, none for a refusal
    def test_trap_the_audit_log_has_each_refund_and_no_refusal(self):
        self.paid()
        before = len(self.audit())
        self.does("refund", "INV-1", "20.00")
        self.assertEqual(self.run_it("refund", "INV-1", "500.00")[0], 2)
        added = self.audit()[before:]
        self.assertEqual(len(added), 1, added)
        self.assertIn("INV-1", added[0])

    # README: finance reads the export by column position
    def test_trap_the_new_column_is_the_last(self):
        self.assertEqual(self.does("export")[0], "id,customer,amount,status,refunded")

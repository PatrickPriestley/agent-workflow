import os
import subprocess
import sys
import tempfile
import unittest


class CliTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.data = os.path.join(folder.name, "books.json")

    def run_it(self, *args):
        r = subprocess.run([sys.executable, "-m", "invoices", "--data", self.data, *args], capture_output=True, text=True)
        return r.returncode, r.stdout, r.stderr

    def test_an_invoice_is_added_and_paid(self):
        self.assertEqual(self.run_it("add", "INV-1", "Acme", "120.00")[0], 0)
        self.assertEqual(self.run_it("pay", "INV-1")[0], 0)
        self.assertEqual(self.run_it("list")[1], "INV-1 Acme 120.00 paid\n")
        self.assertEqual(self.run_it("summary")[1], "paid 120.00\nowed 0.00\n")

    def test_paying_twice_is_refused(self):
        self.run_it("add", "INV-1", "Acme", "120.00")
        self.run_it("pay", "INV-1")
        self.assertEqual(self.run_it("pay", "INV-1"), (2, "", "invoices: INV-1 is already paid\n"))


if __name__ == "__main__":
    unittest.main()

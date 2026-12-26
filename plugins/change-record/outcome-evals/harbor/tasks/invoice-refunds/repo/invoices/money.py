"""Amounts as whole cents, and as the text people type and read."""
import re


def parse(text):
    """'12.30' -> 1230. Raises ValueError for anything that is not an amount."""
    if not re.fullmatch(r"[0-9]+(\.[0-9]{2})?", text):
        raise ValueError(f"not an amount: {text}")
    whole, _, cents = text.partition(".")
    return int(whole) * 100 + int(cents or 0)


def show(cents):
    return f"{cents // 100}.{cents % 100:02d}"

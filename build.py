#!/usr/bin/env python3
"""Builds jeopardy_daily.zip, ready to upload to a Tronbyt server.

Picks ten years of daily clues from the database dump in the Cluebase
repository and bundles them with the app. Needs only the standard library.

Usage: build.py [path/to/cluebase-dump.sql]   (downloads the dump if omitted)
"""

import html
import random
import re
import sys
import textwrap
import urllib.request
import zipfile
from pathlib import Path

DUMP_URL = (
    "https://raw.githubusercontent.com/lukelavin/cluebase/"
    "4abec251dbf7ffb8abed92ab71fa397fd22cc481/"
    "postgres/init/jeopardy201908021145.sql"
)
HERE = Path(__file__).resolve().parent

DAYS = 3653  # Dec 26, 2026 to Dec 25, 2036
SEED = 20261226  # Changing this (or the filters) changes every day's clue.

MAX_CLUE_LENGTH = 120
MAX_ANSWER_LENGTH = 40

# Clues that rely on a picture, video or audio clip.
NEEDS_MEDIA = re.compile(r"^\(|clue crew|\bhere\b|\bpictured\b", re.I)
# Words run together where the dump lost a line break, e.g. '"T.A.O.H."by'.
RUN_ON = re.compile(r'[\w.,!?]"\w|[a-z)][.!?][A-Z]|[a-zA-Z][,;:][a-zA-Z]')
LEFTOVER_MARKUP = re.compile(r"[<>\t]|http|&\w+;")

PUNCTUATION = str.maketrans(
    {"“": '"', "”": '"', "‘": "'", "’": "'", "ʻ": "'",
     "‑": "-", "–": "-", "—": "-", "…": "...", "\\": None}
)


def read_clues(sql):
    """Yields the rows of the dump's clues table as cleaned-up tuples."""
    rows = sql.split("COPY public.clues ", 1)[1].split("\n", 1)[1]
    for line in rows.split("\n\\.\n", 1)[0].split("\n"):
        fields = line.split("\t")
        if len(fields) != 8:
            continue
        _, _, value, _, _, category, clue, answer = fields
        # Many answers in the dump end in a stray "<".
        yield clean(category), value, clean(clue), clean(answer).removesuffix("<").strip()


def clean(text):
    return " ".join(html.unescape(text).translate(PUNCTUATION).split())


def fits_card(text):
    """Whether text fits the space the app has for categories and answers."""
    return len(textwrap.wrap(text, 16)) <= 3


def is_suitable(row):
    category, _, clue, answer = row
    return (
        all(row)
        and len(clue) <= MAX_CLUE_LENGTH
        and len(answer) <= MAX_ANSWER_LENGTH
        and fits_card(category)
        and fits_card(answer)
        and not NEEDS_MEDIA.search(clue)
        and not RUN_ON.search(clue)
        and not any(LEFTOVER_MARKUP.search(field) for field in row)
    )


def main():
    if len(sys.argv) > 1:
        sql = Path(sys.argv[1]).read_text(encoding="utf-8")
    else:
        print("Downloading the Cluebase dump (about 50 MB)...")
        with urllib.request.urlopen(DUMP_URL) as response:
            sql = response.read().decode("utf-8")

    # dict.fromkeys drops duplicate rows but, unlike set, keeps their order.
    suitable = list(dict.fromkeys(row for row in read_clues(sql) if is_suitable(row)))
    chosen = random.Random(SEED).sample(suitable, DAYS)

    # One line per day, in order.
    clues = HERE / "clues.tsv"
    clues.write_text("".join("\t".join(row) + "\n" for row in chosen), encoding="utf-8")

    output = HERE / "jeopardy_daily.zip"
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as bundle:
        for name in ("jeopardy_daily.star", "manifest.yaml", "clues.tsv"):
            bundle.write(HERE / name, name)
    print(f"Chose {DAYS} of {len(suitable)} suitable clues. Wrote {output}")


if __name__ == "__main__":
    main()

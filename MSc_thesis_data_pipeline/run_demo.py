"""Build and validate a local SQLite database from synthetic inputs."""

import argparse
import csv
import sqlite3
import unicodedata
from contextlib import closing
from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
INPUTS = ROOT / "data" / "demo"
SQL = ROOT / "sql"

FRAME_TERMS = (
    ("protect", "spf", "sensitive"),
    ("glow", "radiant", "smooth"),
    ("quick", "daily", "one step"),
    ("men", "shave", "beard"),
)


def read_rows(filename):
    with (INPUTS / filename).open(encoding="utf-8", newline="") as source:
        yield from csv.DictReader(source)


def normalize(text):
    return " ".join(unicodedata.normalize("NFKC", text).casefold().split())


def frame_scores(text):
    counts = [sum(text.count(term) for term in terms) for terms in FRAME_TERMS]
    total = sum(counts)
    return tuple(count / total if total else 0.0 for count in counts)


def load_inputs(db):
    for row in read_rows("products.csv"):
        key, brand, name = (row[col] for col in ("product_id", "brand", "product_name"))
        db.execute("INSERT INTO products VALUES (?, ?, ?)", (key, brand, name))
        aliases = [(key, normalize(alias)) for alias in row["aliases"].split("|")]
        db.executemany("INSERT INTO product_aliases VALUES (?, ?)", aliases)

    for row in read_rows("ads.csv"):
        registered = date.fromisoformat(row["registration_date"])
        week = registered - timedelta(days=registered.weekday())
        text = normalize(row["ad_text"])
        db.execute(
            "INSERT INTO ads VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            (row["ad_id"], row["brand"], week.isoformat(), text, *frame_scores(text)),
        )

    for row in read_rows("attention.csv"):
        week = date.fromisoformat(row["week_start"])
        if week.weekday() != 0:
            raise ValueError(f"Expected a Monday week start, got {week}")
        value = row["attention_index"]
        db.execute(
            "INSERT INTO attention_observations VALUES (?, ?, ?, ?, ?)",
            (row["product_id"], week.isoformat(), row["gender"], row["channel"],
             float(value) if value else None),
        )


def build(output):
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp_dir:
        database = Path(temp_dir) / "attention.sqlite"
        with closing(sqlite3.connect(database)) as db:
            db.executescript((SQL / "schema.sql").read_text(encoding="utf-8"))
            with db:
                load_inputs(db)
            db.executescript((SQL / "models.sql").read_text(encoding="utf-8"))
            failures = db.execute((SQL / "quality_checks.sql").read_text(encoding="utf-8")).fetchall()
            if failures:
                raise ValueError("Data quality checks failed: " + ", ".join(sorted({row[0] for row in failures})))
            mart_rows = db.execute("SELECT COUNT(*) FROM weekly_attention_mart").fetchone()[0]
            print("Product / channel / min. observed weeks / eligible")
            for product, channel, weeks, eligible in db.execute(
                "SELECT * FROM outcome_quality ORDER BY product_id, channel"
            ):
                print(f"  {product} / {channel} / {weeks} / {'yes' if eligible else 'no'}")
        database.replace(output)
    print(f"Built {output} with {mart_rows:,} mart rows. All data quality checks passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", type=Path, default=ROOT / "build" / "attention_demo.sqlite")
    build(parser.parse_args().db.expanduser().resolve())

"""Back up the current database or restore into a new database only."""

import argparse
import os
import re
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("archive", type=Path)
parser.add_argument("--restore-into")
args = parser.parse_args()
name = args.restore_into
if name is None:
    args.archive.parent.mkdir(parents=True, exist_ok=True)
    with args.archive.open("xb") as stream:
        subprocess.run(
            ["pg_dump", "-Fc", "--dbname", os.environ["PGDATABASE"]],
            stdout=stream,
            check=True,
        )
else:
    if not re.fullmatch(r"market_restore_[a-z0-9_]{1,40}", name):
        parser.error("Use a fresh market_restore_* database")
    subprocess.run(
        ["pg_restore", "--list", str(args.archive)],
        stdout=subprocess.DEVNULL,
        check=True,
    )
    subprocess.run(["createdb", name], check=True)
    subprocess.run(
        [
            "pg_restore",
            "--single-transaction",
            "--no-owner",
            "--dbname",
            name,
            str(args.archive),
        ],
        check=True,
    )
    subprocess.run(
        [
            "psql",
            "-X",
            "-v",
            "ON_ERROR_STOP=1",
            "-d",
            name,
            "-c",
            "SELECT count(*),sum(amount) FROM sales",
        ],
        check=True,
    )

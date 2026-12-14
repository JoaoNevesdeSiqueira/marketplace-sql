import hashlib
import sys
from pathlib import Path

import psycopg

ROOT = Path(__file__).parent


def migrate(db):
    db.execute("SELECT pg_advisory_xact_lock(180712)")
    db.execute(
        "CREATE TABLE IF NOT EXISTS migrations(name text PRIMARY KEY, digest text NOT NULL)"
    )
    for path in sorted((ROOT / "migrations").glob("*.sql")):
        sql = path.read_text(encoding="utf8")
        digest = hashlib.sha256(sql.encode()).hexdigest()
        row = db.execute(
            "SELECT digest FROM migrations WHERE name=%s", (path.name,)
        ).fetchone()
        if row:
            if row[0] != digest:
                raise ValueError(f"Changed migration: {path.name}")
            continue
        db.execute(sql)
        db.execute("INSERT INTO migrations VALUES (%s,%s)", (path.name, digest))
    db.execute((ROOT / "roles.sql").read_text(encoding="utf8"))


def run(command):
    with psycopg.connect() as db:
        migrate(db)
        if command == "seed":
            db.execute((ROOT / "seed.sql").read_text(encoding="utf8"))
        elif command != "migrate":
            raise ValueError(command)


if __name__ == "__main__":
    run(sys.argv[1])

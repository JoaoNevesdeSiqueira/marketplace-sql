import json
from pathlib import Path
from statistics import median

import psycopg

root = Path(__file__).resolve().parents[1]
out = root / "benchmark"
out.mkdir(exist_ok=True)
with psycopg.connect() as db, db.transaction(force_rollback=True):
    db.execute("SET LOCAL lock_timeout='2s'")
    db.execute("SET LOCAL max_parallel_workers_per_gather=0")
    if db.execute("SELECT count(*) FROM orders").fetchone() != (100000,):
        raise ValueError("Requires clean demo data")
    for table in ("orders", "payments", "items"):
        db.execute(f"ANALYZE {table}")
    for path, index in zip(
        sorted((root / "queries").glob("*.sql"))[:3],
        ("customer_history", "paid_window", "product_orders"),
        strict=True,
    ):
        query = path.read_text(encoding="utf8")
        rows = db.execute(query).fetchall()
        for label in ("before", "after"):
            with db.transaction(force_rollback=True):
                if label == "before":
                    db.execute(f"DROP INDEX {index}")
                assert db.execute(query).fetchall() == rows
                plans = [
                    db.execute(
                        "EXPLAIN (ANALYZE,BUFFERS,FORMAT JSON) " + query
                    ).fetchone()[0][0]
                    for _ in range(7)
                ]
                times = [p["Execution Time"] for p in plans]
                plan = plans[times.index(median(times))]
                data = {"times_ms": times, "median_plan": plan}
                (out / f"{path.stem}_{label}.json").write_text(
                    json.dumps(data, indent=2) + "\n", encoding="utf8"
                )
                node = plan["Plan"]
                print(
                    path.stem,
                    label,
                    median(times),
                    node["Shared Hit Blocks"],
                    node["Shared Read Blocks"],
                    node["Node Type"],
                )

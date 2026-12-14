"""Export only aggregate metrics from the fictional 2025 dataset."""

import json
from pathlib import Path

import psycopg

root = Path(__file__).resolve().parents[1]
with psycopg.connect() as db:
    db.execute("SET LOCAL ROLE market_bi")
    rows = db.execute("""SELECT extract(month FROM month)::int,orders_count,revenue
        FROM monthly WHERE month BETWEEN '2025-01-01' AND '2025-12-01' ORDER BY month""").fetchall()
    if len(rows) != 12:
        raise ValueError("Expected 12 months. Run the demo seed first.")
    data = [[month, count, int(revenue * 100)] for month, count, revenue in rows]

template = (root / "scripts/report.html").read_text(encoding="utf8")
dest = root / "reports/marketplace.html"
dest.parent.mkdir(exist_ok=True)
dest.write_text(
    template.replace("/*DATA*/[]", json.dumps(data)), encoding="utf8", newline="\n"
)
print(dest)

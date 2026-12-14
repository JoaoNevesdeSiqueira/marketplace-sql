from decimal import Decimal

import psycopg
import pytest

from market import ROOT, run

queries = sorted((ROOT / "queries").glob("*.sql"))


@pytest.fixture(scope="module")
def loaded(sandbox):
    run("seed")
    run("seed")
    with psycopg.connect() as db:
        assert len(queries) == 20
        assert db.execute("SELECT count(*) FROM orders").fetchone() == (100000,)
        assert db.execute("SELECT count(*) FROM items").fetchone() == (200000,)
        assert db.execute("SELECT count(*),sum(amount) FROM payments").fetchone() == (
            90000,
            Decimal("89065782.70"),
        )
        db.execute("SET ROLE market_bi")
        yield db


@pytest.mark.parametrize("path", queries, ids=lambda p: p.stem)
def test_report(loaded, path):
    n = int(path.name[:2])
    rows = loaded.execute(path.read_text(encoding="utf8")).fetchall()
    expected = {
        1: 4,
        2: 1,
        3: 44,
        5: 7,
        6: 220,
        7: 2,
        9: 1,
        10: 10,
        11: 34,
        12: 2400,
        13: 12,
        14: 12,
        15: 78,
        16: 19780,
        17: 10,
        18: 7,
        19: 1,
        20: 0,
    }
    if n in expected:
        assert len(rows) == expected[n]
    elif n == 8:
        assert rows and all(row[-1] >= Decimal("989.62") for row in rows)
    else:
        assert rows and all(row[-1] < 5 for row in rows)
    if n == 2:
        assert rows == [(278, Decimal("269987.50"))]
    if n == 5:
        assert sum(row[-1] for row in rows) == Decimal("89065782.70")
    if n == 11:
        assert rows[0][-1] == sum(row[-1] for row in rows[1:4])
    if n == 12:
        assert rows[0][-1] == 1
    if n == 13:
        assert rows[-1][-1] == Decimal("89065782.70")
    if n == 14:
        assert rows[0][-1] is None and rows[1][-1] == Decimal("-8.38")
    if n == 15:
        assert all(0 < v <= 100 and (a != b or v == 100) for a, b, _, v in rows)
    if n == 16:
        assert {row[-1] for row in rows} == {"regular", "champion", "at risk"}

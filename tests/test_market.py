import os
import uuid
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier

import psycopg
import pytest
from psycopg import errors, sql

from market import migrate, run


@pytest.fixture(scope="session", autouse=True)
def sandbox():
    name = "test_" + uuid.uuid4().hex
    original = os.environ["PGDATABASE"]
    with psycopg.connect(autocommit=True) as admin:
        ident = sql.Identifier(name)
        admin.execute(sql.SQL("CREATE DATABASE {}").format(ident))
        os.environ["PGDATABASE"] = name
        try:
            run("migrate")
            run("migrate")
            yield
        finally:
            os.environ["PGDATABASE"] = original
            admin.execute(sql.SQL("DROP DATABASE {}").format(ident))


@pytest.fixture
def db():
    with psycopg.connect() as conn:
        conn.execute("""
        INSERT INTO customers VALUES (-1,'test@example.invalid','SP');
        INSERT INTO categories VALUES (-1,NULL,'test');
        INSERT INTO sellers VALUES (-1,'test');
        INSERT INTO products VALUES (-2,-1,-1,'A',10),(-1,-1,-1,'B',20);
        INSERT INTO inventory VALUES (-2,1),(-1,0);
        INSERT INTO coupons VALUES ('TEST',15);
        INSERT INTO orders(id,customer_id,coupon) VALUES (-1,-1,'TEST'),(-2,-1,NULL),(-3,-1,NULL);
        INSERT INTO items VALUES (-1,-2,1,9.99),(-2,-2,1,10);
        """)
        try:
            yield conn
        finally:
            conn.rollback()


@pytest.mark.parametrize(
    "statement,error",
    [
        ("UPDATE inventory SET available=-1", errors.CheckViolation),
        ("INSERT INTO reviews VALUES (-3,-2,4)", errors.ForeignKeyViolation),
        (
            "INSERT INTO customers VALUES (0,'test@example.invalid','RJ')",
            errors.UniqueViolation,
        ),
        ("INSERT INTO items VALUES (-1,-2,1,10)", errors.UniqueViolation),
        ("UPDATE categories SET parent_id=id", errors.CheckViolation),
        ("UPDATE products SET price='NaN'", errors.CheckViolation),
        ("UPDATE items SET quantity=0", errors.CheckViolation),
        ("INSERT INTO reviews VALUES (-1,-2,6)", errors.CheckViolation),
    ],
)
def test_constraint(db, statement, error):
    with pytest.raises(error):
        db.execute(statement)


def test_checkout(db):
    db.execute("SET LOCAL ROLE market_app; CALL checkout(-1); RESET ROLE")
    assert (
        str(db.execute("SELECT amount FROM payments WHERE order_id=-1").fetchone()[0])
        == "8.49"
    )
    assert db.execute(
        "SELECT previous,current_qty FROM stock_log WHERE product_id=-2"
    ).fetchall() == [(1, 0)]
    with pytest.raises(errors.RaiseException, match="unavailable"):
        db.execute("CALL checkout(-1)")


def test_atomic(db):
    db.execute("INSERT INTO items VALUES(-1,-1,1,20)")
    with pytest.raises(errors.RaiseException, match="insufficient"), db.transaction():
        db.execute("CALL checkout(-1)")
    assert db.execute(
        "SELECT available FROM inventory WHERE product_id=-2"
    ).fetchone() == (1,)
    assert not db.execute("SELECT FROM stock_log WHERE product_id=-2").fetchall()
    with pytest.raises(errors.RaiseException, match="empty"):
        db.execute("CALL checkout(-3)")


@pytest.mark.parametrize(
    "role,statement",
    [
        ("market_app", "UPDATE inventory SET available=5"),
        ("market_bi", "CALL checkout(-1)"),
        ("market_bi", "SELECT email FROM customers"),
    ],
)
def test_roles(db, role, statement):
    db.execute(sql.SQL("SET LOCAL ROLE {}").format(sql.Identifier(role)))
    with pytest.raises(errors.InsufficientPrivilege):
        db.execute(statement)


def test_checksum(db):
    db.execute("UPDATE migrations SET digest='invalid'")
    with pytest.raises(ValueError):
        migrate(db)


def test_race(db):
    gate = Barrier(2, timeout=10)

    def buy(order):
        try:
            with psycopg.connect() as other:
                other.execute("SET LOCAL statement_timeout='10s'")
                gate.wait()
                other.execute(sql.SQL("CALL checkout({})").format(sql.Literal(order)))
            return "paid"
        except errors.RaiseException as exc:
            return exc.diag.message_primary

    db.commit()
    try:
        with ThreadPoolExecutor(max_workers=2) as pool:
            assert sorted(pool.map(buy, [-1, -2])) == ["insufficient stock", "paid"]
        assert db.execute(
            "SELECT available FROM inventory WHERE product_id=-2"
        ).fetchone() == (0,)
        assert db.execute(
            "SELECT count(*) FROM payments WHERE order_id<0"
        ).fetchone() == (1,)
    finally:
        db.rollback()
        for table in (
            "stock_log",
            "payments",
            "items",
            "orders",
            "inventory",
            "products",
            "sellers",
            "categories",
            "customers",
            "coupons",
        ):
            key = {
                "stock_log": "product_id",
                "payments": "order_id",
                "items": "order_id",
                "inventory": "product_id",
            }.get(table, "id")
            where = (
                sql.SQL("code='TEST'")
                if table == "coupons"
                else sql.SQL("{}<0").format(sql.Identifier(key))
            )
            db.execute(
                sql.SQL("DELETE FROM {} WHERE {}").format(sql.Identifier(table), where)
            )
        db.commit()

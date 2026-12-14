import os
import uuid

import psycopg
import pytest
from psycopg import sql

from market import run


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

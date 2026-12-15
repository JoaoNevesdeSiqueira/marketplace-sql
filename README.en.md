# ![Marketplace SQL](docs/img/cover-en.svg)

A PostgreSQL 18 lab for backend and analytics interviews. A deterministic dataset includes 100,000 fictional orders, 200,000 line items and 90,000 payments. Explore [20 queries](docs/queries.md), [query plans](docs/performance.md) and the [interactive sales report](https://joaonevesdesiqueira.github.io/marketplace-sql/img/marketplace.html).

Run `docker compose up -d --build`. The lab container migrates and seeds the database once. Check `docker compose logs lab`, then run `docker compose run --rm lab -m pytest -q`. Use `docker compose down` to stop the database while keeping its volume.

Checkout locks inventory rows in product order. Two competing transactions can purchase only one final unit. The test suite also covers rollback, auditing, BI access and financial reconciliation. See the [Portuguese guide](README.md) for the native setup, coverage scope and recovery commands.

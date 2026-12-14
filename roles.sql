DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='market_app') THEN
        CREATE ROLE market_app NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='market_bi') THEN
        CREATE ROLE market_bi NOLOGIN;
    END IF;
END $$;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO market_app, market_bi;
GRANT EXECUTE ON PROCEDURE checkout(bigint) TO market_app;
GRANT SELECT ON products,inventory,totals TO market_app;
GRANT SELECT ON sales,monthly,totals,orders,items,payments,deliveries,reviews,
    inventory,products,sellers,categories,coupons TO market_bi;
GRANT SELECT(id,region) ON customers TO market_bi;

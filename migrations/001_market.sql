CREATE TABLE customers (
    id bigint PRIMARY KEY,
    email text UNIQUE NOT NULL,
    region text NOT NULL
);
CREATE TABLE sellers (id bigint PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE categories (
    id bigint PRIMARY KEY,
    parent_id bigint REFERENCES categories,
    name text NOT NULL UNIQUE,
    CHECK (parent_id < id)
);
CREATE TABLE products (
    id bigint PRIMARY KEY,
    category_id bigint NOT NULL REFERENCES categories,
    seller_id bigint NOT NULL REFERENCES sellers,
    name text NOT NULL,
    price numeric(12,2) NOT NULL CHECK (price > 0 AND price < 'Infinity'),
    UNIQUE (seller_id, name)
);
CREATE TABLE inventory (
    product_id bigint PRIMARY KEY REFERENCES products,
    available integer NOT NULL CHECK (available >= 0)
);
CREATE TABLE coupons (
    code text PRIMARY KEY,
    percent_off integer NOT NULL CHECK (percent_off BETWEEN 1 AND 90)
);
CREATE TABLE orders (
    id bigint PRIMARY KEY,
    customer_id bigint NOT NULL REFERENCES customers,
    placed_at timestamptz NOT NULL DEFAULT now(),
    coupon text REFERENCES coupons,
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed','cancelled'))
);
CREATE TABLE items (
    order_id bigint REFERENCES orders,
    product_id bigint REFERENCES products,
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(12,2) NOT NULL CHECK (unit_price > 0 AND unit_price < 'Infinity'),
    PRIMARY KEY (order_id, product_id)
);
CREATE TABLE payments (
    order_id bigint PRIMARY KEY REFERENCES orders,
    amount numeric(16,2) NOT NULL CHECK (amount > 0 AND amount < 'Infinity'),
    paid_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE deliveries (
    order_id bigint PRIMARY KEY REFERENCES orders,
    tracking text UNIQUE NOT NULL,
    shipped_at timestamptz NOT NULL,
    delivered_at timestamptz CHECK (delivered_at >= shipped_at)
);
CREATE TABLE reviews (
    order_id bigint,
    product_id bigint,
    rating smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id, product_id) REFERENCES items
);
CREATE TABLE stock_log (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id bigint NOT NULL REFERENCES products,
    previous integer NOT NULL,
    current_qty integer NOT NULL,
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    actor text NOT NULL DEFAULT session_user
);
CREATE FUNCTION log_stock() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO stock_log(product_id, previous, current_qty)
    VALUES (NEW.product_id, OLD.available, NEW.available);
    RETURN NEW;
END $$;
CREATE TRIGGER stock_change AFTER UPDATE OF available ON inventory
FOR EACH ROW WHEN (OLD.available IS DISTINCT FROM NEW.available)
EXECUTE FUNCTION log_stock();

CREATE VIEW totals AS
SELECT i.order_id, sum(i.quantity * i.unit_price) AS gross,
       round(sum(i.quantity * i.unit_price) * (100 - coalesce(c.percent_off,0)) / 100, 2) AS due
FROM items i JOIN orders o ON o.id = i.order_id
LEFT JOIN coupons c ON c.code = o.coupon
GROUP BY i.order_id, c.percent_off;

CREATE PROCEDURE checkout(p_order bigint)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp AS $$
DECLARE
    line record;
    total numeric;
BEGIN
    PERFORM 1 FROM orders WHERE id = p_order AND status = 'open' FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'order unavailable'; END IF;
    SELECT due INTO total FROM totals WHERE order_id = p_order;
    IF total IS NULL THEN RAISE EXCEPTION 'empty order'; END IF;
    -- All checkouts acquire product locks in the same order.
    FOR line IN SELECT * FROM items WHERE order_id = p_order ORDER BY product_id LOOP
        PERFORM 1 FROM inventory WHERE product_id = line.product_id
            AND available >= line.quantity FOR UPDATE;
        IF NOT FOUND THEN RAISE EXCEPTION 'insufficient stock'; END IF;
        UPDATE inventory SET available = available - line.quantity
        WHERE product_id = line.product_id;
    END LOOP;
    INSERT INTO payments(order_id,amount) VALUES (p_order,total);
    UPDATE orders SET status = 'closed' WHERE id = p_order;
END $$;
REVOKE ALL ON PROCEDURE checkout(bigint) FROM PUBLIC;
CREATE VIEW sales AS
SELECT o.id AS order_id, o.customer_id, p.amount, p.paid_at,
       date_trunc('month', p.paid_at AT TIME ZONE 'UTC')::date AS month
FROM orders o JOIN payments p ON p.order_id = o.id WHERE o.status = 'closed';
CREATE MATERIALIZED VIEW monthly AS
SELECT month, count(*) AS orders_count, sum(amount) AS revenue
FROM sales GROUP BY month;
CREATE UNIQUE INDEX monthly_key ON monthly(month);

-- Fixed namespace 42. Existing demo data is never replaced.
CREATE TABLE IF NOT EXISTS demo_seed (version integer PRIMARY KEY);
DO $$
BEGIN
    IF EXISTS (SELECT FROM demo_seed WHERE version=42) THEN RETURN; END IF;
    INSERT INTO demo_seed VALUES (42);
    INSERT INTO customers
    SELECT n, 'buyer' || n || '@example.invalid',
        (ARRAY['SP','RJ','MG','BA','PR','PE','RS'])[1 + n % 7]
    FROM generate_series(1,20000) n;
    INSERT INTO sellers SELECT n, 'Seller ' || n FROM generate_series(1,200) n;
    INSERT INTO categories VALUES (1,NULL,'Catalog'),(2,1,'Home'),(3,1,'Sports'),(4,1,'Tech');
    INSERT INTO categories SELECT n,2+n%3,'Group ' || n FROM generate_series(5,34) n;
    INSERT INTO products
    SELECT n,5+n%30,1+n%200,'SKU ' || n,5+(n*937%49900)/100.0
    FROM generate_series(1,5000) n;
    -- Snapshot after historical sales, not the opening balance.
    INSERT INTO inventory SELECT id,id%91 FROM products;
    INSERT INTO coupons VALUES ('WELCOME',10),('SALE',20);
    INSERT INTO orders
    SELECT n, 1+('x'||left(md5('42:user:'||n),7))::bit(28)::int%20000,
        timestamptz '2025-01-01 00:00:00+00' + interval '1 second' *
        (('x'||left(md5('42:time:'||n),7))::bit(28)::int%31536000),
        CASE WHEN n%13=0 THEN 'SALE' WHEN n%7=0 THEN 'WELCOME' END,
        CASE WHEN n%10=0 THEN 'cancelled' ELSE 'closed' END
    FROM generate_series(1,100000) n;
    INSERT INTO items
    SELECT o.id,p.id,1+(o.id+j)%3,p.price
    FROM orders o CROSS JOIN generate_series(0,1) j
    JOIN products p ON true
    WHERE p.id=1+(('x'||left(md5('42:sku:'||o.id),7))::bit(28)::int+j*17)%5000;
    INSERT INTO payments
    SELECT o.id,t.due,o.placed_at FROM orders o JOIN totals t ON t.order_id=o.id
    WHERE o.status='closed';
    INSERT INTO deliveries
    SELECT order_id,'PKG-'||order_id,paid_at+interval '24 hours',
        CASE WHEN order_id%17<>0 THEN paid_at+interval '24 hours'*(2+order_id%8) END
    FROM payments;
    INSERT INTO reviews
    SELECT d.order_id,i.product_id,1+(d.order_id+i.product_id)%5
    FROM deliveries d JOIN items i USING(order_id)
    WHERE d.delivered_at IS NOT NULL AND d.order_id%4=1;
    REFRESH MATERIALIZED VIEW monthly;
END $$;
ANALYZE orders;
ANALYZE payments;
ANALYZE items;

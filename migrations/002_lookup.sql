CREATE INDEX customer_history ON orders(customer_id,placed_at DESC);
CREATE INDEX paid_window ON payments(paid_at);
CREATE INDEX product_orders ON items(product_id,order_id);

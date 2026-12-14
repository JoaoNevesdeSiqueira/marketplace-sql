-- Quais foram os dez últimos pedidos do cliente 42?
SELECT id, placed_at, status FROM orders
WHERE customer_id=42 ORDER BY placed_at DESC, id LIMIT 10;

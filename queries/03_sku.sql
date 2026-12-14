-- Em quais pedidos aparece o produto 42, inclusive cancelados?
SELECT order_id FROM items WHERE product_id=42 ORDER BY order_id;

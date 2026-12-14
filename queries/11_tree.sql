-- Qual o valor bruto pago por ramo? Cada ancestral inclui seus descendentes.
WITH RECURSIVE tree(root, node) AS (
    SELECT id,id FROM categories
    UNION ALL
    SELECT t.root,c.id FROM tree t JOIN categories c ON c.parent_id=t.node
)
SELECT c.id,c.name,sum(i.unit_price*i.quantity) AS gross FROM tree t
JOIN categories c ON c.id=t.root JOIN products p ON p.category_id=t.node
JOIN items i ON i.product_id=p.id JOIN sales s USING(order_id)
GROUP BY c.id,c.name ORDER BY c.id;

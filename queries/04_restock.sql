-- Quais produtos têm menos de cinco unidades?
SELECT p.id, p.name, i.available FROM products p JOIN inventory i ON i.product_id=p.id
WHERE i.available<5 ORDER BY i.available, p.id;

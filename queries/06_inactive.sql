-- Quais clientes ainda não pagaram nenhum pedido?
SELECT c.id FROM customers c WHERE NOT EXISTS
(SELECT 1 FROM sales s WHERE s.customer_id=c.id) ORDER BY c.id;

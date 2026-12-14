-- Quais clientes gastaram acima do tíquete médio por compra?
SELECT customer_id, round(avg(amount),2) AS ticket FROM sales
GROUP BY customer_id HAVING avg(amount) > (SELECT avg(amount) FROM sales)
ORDER BY ticket DESC, customer_id;

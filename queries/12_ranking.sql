-- Como os vendedores se classificam por valor bruto em cada mês?
WITH revenue AS (
    SELECT month,p.seller_id,sum(i.quantity*i.unit_price) AS gross
    FROM sales JOIN items i USING(order_id) JOIN products p ON p.id=i.product_id
    GROUP BY month,p.seller_id
)
SELECT *,dense_rank() OVER (PARTITION BY month ORDER BY gross DESC) AS position
FROM revenue ORDER BY month,position,seller_id;

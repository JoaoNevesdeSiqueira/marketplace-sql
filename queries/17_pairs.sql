-- Quais pares de produtos aparecem juntos com maior frequência?
SELECT a.product_id AS first_sku,b.product_id AS second_sku,count(*) AS purchases
FROM items a JOIN items b ON a.order_id=b.order_id AND a.product_id<b.product_id
JOIN payments p ON p.order_id=a.order_id GROUP BY 1,2 ORDER BY 3 DESC,1,2 LIMIT 10;

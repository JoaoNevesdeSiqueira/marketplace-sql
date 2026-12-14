-- Quanto cada região pagou após descontos?
SELECT c.region, count(*) AS purchases, sum(s.amount) AS revenue
FROM customers c JOIN sales s ON s.customer_id=c.id GROUP BY c.region ORDER BY revenue DESC, c.region;

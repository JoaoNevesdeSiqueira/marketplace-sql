-- Qual a taxa de cancelamento em cada região?
SELECT region,round(100.0*count(*) FILTER (WHERE status='cancelled')/count(*),2) AS cancelled_pct
FROM customers c JOIN orders o ON o.customer_id=c.id GROUP BY region ORDER BY region;

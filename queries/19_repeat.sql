-- Quantos dias em média separam a primeira e a segunda compra?
WITH purchases AS (
    SELECT customer_id,paid_at,lag(paid_at) OVER w AS prior,row_number() OVER w AS n
    FROM sales WINDOW w AS (PARTITION BY customer_id ORDER BY paid_at,order_id)
)
SELECT round(avg(extract(epoch FROM paid_at-prior))/86400,2) AS days FROM purchases WHERE n=2;

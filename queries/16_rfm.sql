-- Quais clientes combinam compra recente, frequência e valor altos em 01/01/2026?
WITH metrics AS (
    SELECT customer_id,date '2026-01-01'-max((paid_at AT TIME ZONE 'UTC')::date) AS days,
           count(*) AS frequency,sum(amount) AS monetary
    FROM sales WHERE paid_at<'2026-01-01 00:00+00' GROUP BY customer_id
), scores AS (
    SELECT *,ntile(5) OVER (ORDER BY days DESC,customer_id) AS r,
           ntile(5) OVER (ORDER BY frequency,customer_id) AS f,
           ntile(5) OVER (ORDER BY monetary,customer_id) AS m FROM metrics
)
SELECT *,CASE WHEN least(r,f,m)>=4 THEN 'champion' WHEN r=1 THEN 'at risk'
    ELSE 'regular' END AS segment FROM scores ORDER BY customer_id;

-- Que fração da coorte de primeira compra voltou em cada mês observado?
WITH active AS (
    SELECT DISTINCT customer_id,month,min(month) OVER (PARTITION BY customer_id) AS cohort FROM sales
), counts AS (
    SELECT cohort,month,count(*) AS buyers FROM active GROUP BY cohort,month
)
SELECT cohort,month,buyers,round(100.0*buyers/first_value(buyers)
    OVER (PARTITION BY cohort ORDER BY month),2) AS retained_pct
FROM counts ORDER BY cohort,month;

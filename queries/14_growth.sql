-- Qual a variação percentual em relação ao mês anterior? Lacunas ficam nulas.
WITH pairs AS (
    SELECT month,revenue,lag(revenue) OVER w AS previous, lag(month) OVER w AS prior
    FROM monthly WINDOW w AS (ORDER BY month)
)
SELECT month, CASE WHEN prior+interval '1 month'=month
    THEN round(100*(revenue-previous)/nullif(previous,0),2) END AS growth
FROM pairs ORDER BY month;

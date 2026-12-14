-- Qual a receita acumulada ao fim de cada mês?
SELECT month,revenue,sum(revenue) OVER (ORDER BY month ROWS UNBOUNDED PRECEDING) AS accumulated
FROM monthly ORDER BY month;

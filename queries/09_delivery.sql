-- Qual o prazo mediano e o percentil 90 das entregas concluídas?
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY delivered_at-shipped_at) AS median,
       percentile_cont(0.9) WITHIN GROUP (ORDER BY delivered_at-shipped_at) AS p90
FROM deliveries WHERE delivered_at IS NOT NULL;

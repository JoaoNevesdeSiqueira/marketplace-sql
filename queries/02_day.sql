-- Quanto recebemos no primeiro dia de julho em UTC?
SELECT count(*) AS purchases, sum(amount) AS revenue FROM payments
WHERE paid_at >= '2025-07-01 00:00+00' AND paid_at < '2025-07-02 00:00+00';

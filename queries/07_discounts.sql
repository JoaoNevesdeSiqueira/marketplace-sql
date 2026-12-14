-- Quanto cada cupom concedeu em descontos efetivos?
SELECT o.coupon, count(*) AS uses, sum(t.gross-p.amount) AS discount
FROM orders o JOIN totals t ON t.order_id=o.id JOIN payments p USING(order_id)
WHERE o.coupon IS NOT NULL GROUP BY o.coupon ORDER BY o.coupon;

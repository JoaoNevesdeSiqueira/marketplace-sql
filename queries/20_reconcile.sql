-- Quais pedidos têm divergência entre fechamento, itens e pagamento? Esperado zero.
SELECT o.id FROM orders o LEFT JOIN totals t ON t.order_id=o.id
LEFT JOIN payments p ON p.order_id=o.id
WHERE (o.status='closed' AND (t.due IS NULL OR p.amount IS DISTINCT FROM t.due))
   OR (o.status<>'closed' AND p.order_id IS NOT NULL) ORDER BY o.id;

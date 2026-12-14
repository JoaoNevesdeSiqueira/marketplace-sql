-- Quais vendedores têm melhor nota com pelo menos cem avaliações?
SELECT p.seller_id, count(*) AS votes, round(avg(r.rating),3) AS score
FROM reviews r JOIN products p ON p.id=r.product_id
GROUP BY p.seller_id HAVING count(*)>=100 ORDER BY score DESC,p.seller_id LIMIT 10;

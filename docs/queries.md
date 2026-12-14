# Perguntas para explorar

As consultas usam os valores pagos após desconto, exceto os relatórios de produtos, vendedores e categorias, que usam o bruto dos itens de pedidos pagos. Um pedido pode conter várias lojas. Somar o pagamento inteiro para cada item duplicaria receita. O calendário de análise é UTC. Em RFM, empates entre clientes são desfeitos pelo identificador. As coortes exibem apenas meses com atividade.

| SQL | Pergunta |
| --- | --- |
| [01 · history](../queries/01_history.sql) | Quais foram os dez últimos pedidos do cliente 42? |
| [02 · day](../queries/02_day.sql) | Quanto recebemos no primeiro dia de julho em UTC? |
| [03 · sku](../queries/03_sku.sql) | Em quais pedidos aparece o produto 42, inclusive cancelados? |
| [04 · restock](../queries/04_restock.sql) | Quais produtos têm menos de cinco unidades? |
| [05 · regions](../queries/05_regions.sql) | Quanto cada região pagou após descontos? |
| [06 · inactive](../queries/06_inactive.sql) | Quais clientes ainda não pagaram nenhum pedido? |
| [07 · discounts](../queries/07_discounts.sql) | Quanto cada cupom concedeu em descontos efetivos? |
| [08 · ticket](../queries/08_ticket.sql) | Quais clientes gastaram acima do tíquete médio por compra? |
| [09 · delivery](../queries/09_delivery.sql) | Qual o prazo mediano e o percentil 90 das entregas concluídas? |
| [10 · ratings](../queries/10_ratings.sql) | Quais vendedores têm melhor nota com pelo menos cem avaliações? |
| [11 · tree](../queries/11_tree.sql) | Qual o valor bruto pago por ramo? Cada ancestral inclui seus descendentes. |
| [12 · ranking](../queries/12_ranking.sql) | Como os vendedores se classificam por valor bruto em cada mês? |
| [13 · running](../queries/13_running.sql) | Qual a receita acumulada ao fim de cada mês? |
| [14 · growth](../queries/14_growth.sql) | Qual a variação percentual em relação ao mês anterior? Lacunas ficam nulas. |
| [15 · cohort](../queries/15_cohort.sql) | Que fração da coorte de primeira compra voltou em cada mês observado? |
| [16 · rfm](../queries/16_rfm.sql) | Quais clientes combinam compra recente, frequência e valor altos em 01/01/2026? |
| [17 · pairs](../queries/17_pairs.sql) | Quais pares de produtos aparecem juntos com maior frequência? |
| [18 · cancellations](../queries/18_cancellations.sql) | Qual a taxa de cancelamento em cada região? |
| [19 · repeat](../queries/19_repeat.sql) | Quantos dias em média separam a primeira e a segunda compra? |
| [20 · reconcile](../queries/20_reconcile.sql) | Quais pedidos têm divergência entre fechamento, itens e pagamento? Esperado zero. |

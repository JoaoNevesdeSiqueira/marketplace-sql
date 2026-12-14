# Três caminhos de acesso

Medição local em 13/12/2026 no Windows x64, Ryzen 5 5600, 32 GB de RAM, PostgreSQL 18.7, shared_buffers de 128 MB e work_mem de 4 MB. Base fictícia com 100 mil pedidos, 90 mil pagamentos e 200 mil itens. Os seis JSON em [benchmark](../benchmark/) guardam os tempos individuais e o plano da execução mediana.

| Pergunta | Sem índice | Com índice | Blocos em cache antes → depois |
| --- | ---: | ---: | ---: |
| Histórico do cliente 42 | 5,471 ms | 0,038 ms | 770 → 7 |
| Pagamentos de 01/07/2025 UTC | 5,758 ms | 0,201 ms | 574 → 221 |
| Pedidos do produto 42 | 12,215 ms | 0,027 ms | 1.471 → 4 |

O [programa](../scripts/benchmark.py) atualiza estatísticas, desliga o paralelismo da sessão e retira um índice por vez dentro de transação revertida. Em cada cenário, uma execução de aquecimento também confere a igualdade das linhas. A mediana usa sete execuções com EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON). A tabela informa Execution Time do servidor. Planejamento, rede e transferência ao cliente ficam fora. Nos seis planos medianos, Shared Read Blocks foi zero. A comparação mede cache quente em um único processo cliente. Não extrapole para disco frio ou tráfego concorrente.

1. **Histórico**. O índice customer_history restringiu o acesso a quatro pedidos por bitmap. O plano ainda ordenou os resultados, pois o desempate usa o id. O ganho veio da redução de blocos.
2. **Dia**. O intervalo semiaberto em paid_at cobre 278 pagamentos. O bitmap localizou as páginas que contêm esses horários. As linhas estão dispersas, por isso ainda foram necessários 221 acessos a blocos.
3. **Produto**. A chave primária começa por order_id. O índice product_orders inverte a ordem e cobre as duas colunas. O plano mudou de varredura sequencial com ordenação para Index Only Scan. A visibilidade das páginas pode exigir visitas à tabela após escritas.

Os índices custam espaço e manutenção nas inserções. Para relatórios que leem o ano inteiro, uma varredura sequencial pode continuar sendo a melhor escolha. Rode o estudo somente em cópia descartável, pois DROP INDEX obtém bloqueios mesmo com rollback.

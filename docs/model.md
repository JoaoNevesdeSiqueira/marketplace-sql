# Modelo e dicionário

```mermaid
erDiagram
    customers ||--o{ orders : places
    coupons o|--o{ orders : discounts
    orders ||--o{ items : contains
    sellers ||--o{ products : offers
    categories o|--o{ categories : groups
    categories ||--o{ products : classifies
    products ||--o{ items : identifies
    products ||--o| inventory : holds
    inventory ||--o{ stock_log : records
    orders ||--o| payments : receives
    orders ||--o| deliveries : ships
    items ||--o| reviews : rates
```

A relação do saldo com o histórico é lógica. O registro de auditoria aponta diretamente para o produto. Consulte os tipos, nulabilidade e restrições na [migração inicial](../migrations/001_market.sql). Os identificadores são bigint. Valores comerciais usam numeric com duas casas em BRL. Instantes usam timestamptz.

| Relação | Chave | Atributos e regra |
| --- | --- | --- |
| customers | id | email único e region de cadastro. BI lê apenas id e region. |
| sellers | id | name identifica uma loja fictícia. |
| categories | id | name único e parent_id opcional. O pai deve ter id menor, impedindo ciclos mas exigindo criação ordenada. |
| products | id | seller_id, category_id, name único por vendedor e price positivo de catálogo. |
| inventory | product_id | available conta unidades livres, nunca negativas. Ausência da linha impede venda. |
| stock_log | id | product_id, previous, current_qty, changed_at e actor da sessão. Mudanças de saldo, inclusive reposições, deixam histórico. |
| coupons | code | percent_off de 1 a 90. Códigos são tratados como imutáveis pelo fluxo da aplicação. |
| orders | id | customer_id, placed_at, coupon opcional e status open, closed ou cancelled. |
| items | order_id e product_id | quantity e unit_price positivos no momento da compra. |
| payments | order_id | amount pago após desconto e paid_at. Um único pagamento integral. |
| deliveries | order_id | tracking único, shipped_at e delivered_at opcional. Uma remessa consolidada por pedido. |
| reviews | order_id e product_id | rating de 1 a 5 vinculado a um item existente. |
| migrations | name | digest SHA-256 detecta alterações de migrações aplicadas. |
| demo_seed | version | marca a carga da versão 42 para impedir duplicação. |

## Como a normalização evita erros

Na 1FN, os itens têm linhas próprias. Na 2FN, quantidade e preço negociado dependem do par pedido e produto. O nome do produto não depende do pedido e fica no catálogo. Na 3FN, o nome da loja depende de seller_id e fica em sellers. O pedido guarda o identificador do cliente, sem repetir o e-mail. A categoria aponta para a categoria superior em vez de armazenar o caminho inteiro.

O preço do item registra o acordo na venda e pode divergir do preço atual. O valor pago é o fato financeiro que permite reconciliação. A desnormalização deliberada está no saldo disponível e na visão materializada monthly, que guarda os totais derivados de sales. O saldo é atualizado sob bloqueio. O relatório precisa de REFRESH MATERIALIZED VIEW monthly depois de novas vendas. A view totals calcula valor bruto e devido sem replicar o desconto em cada item.

## Fronteiras da demonstração

O administrador prepara pedidos abertos. A aplicação executa checkout e consulta catálogo, saldo e totais. A equipe de BI consulta relações autorizadas. Os grupos são NOLOGIN e a conta de laboratório administra funções e bancos de teste. Em ambiente compartilhado, separe o proprietário da aplicação e atribua os papéis a logins individuais. O checkout simula a liquidação no banco. Integração externa exigiria idempotência, conciliação assíncrona e tratamento de estornos. A guarda contra concorrência pressupõe que o administrador não edite carrinhos durante o fechamento.

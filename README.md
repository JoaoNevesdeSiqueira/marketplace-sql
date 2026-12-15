# ![Marketplace SQL](docs/img/cover.svg)

Um laboratório para quem desenvolve sistemas de vendas ou analisa pedidos. Como impedir que dois clientes comprem a última unidade? Como calcular o faturamento sem contar um pagamento duas vezes?

[![Testes com PostgreSQL](https://github.com/JoaoNevesdeSiqueira/marketplace-sql/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/JoaoNevesdeSiqueira/marketplace-sql/actions/workflows/check.yml)
[![PostgreSQL 18.7](https://img.shields.io/badge/PostgreSQL-18.7-336791)](compose.yaml)
[![MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-236957)](LICENSE)
**[Abrir relatório interativo](https://joaonevesdesiqueira.github.io/marketplace-sql/img/marketplace.html)** · [English](README.en.md) · [20 consultas](docs/queries.md) · [Modelo e dicionário](docs/model.md) · [Estudo de índices](docs/performance.md)

[![Vendas de 2025, dados fictícios](docs/img/vendas.png)](https://joaonevesdesiqueira.github.io/marketplace-sql/img/marketplace.html)

Abra o [relatório online](https://joaonevesdesiqueira.github.io/marketplace-sql/img/marketplace.html) ou baixe o [arquivo HTML](docs/img/marketplace.html). Alterne entre receita e pedidos pagos, depois selecione um mês. O arquivo funciona offline. A captura mostra maio, o mês com maior receita nesta amostra fictícia.

## Experimente com Docker

Com Docker e Compose, execute na raiz do projeto.

```sh
docker compose up -d --build
docker compose logs -f lab
```

O serviço lab aplica as migrações, gera a carga 42 uma vez e termina com código zero. O banco continua ativo em rede interna. Para repetir a carga sem duplicar linhas, use `docker compose run --rm lab`. O acesso administrativo local usa market_admin e o banco market. Para trocar a senha de exemplo antes de começar, copie .env.example para .env e ajuste MARKET_PASSWORD. Use somente um ambiente de laboratório.

```sh
docker compose exec db psql -U market_admin -d market -c "SET ROLE market_bi; SELECT * FROM monthly ORDER BY month;"
docker compose run --rm lab scripts/report.py
```

Abra `reports/marketplace.html`. Para executar um arquivo no PowerShell, use `Get-Content -Raw queries/13_running.sql | docker compose exec -T db psql -X -U market_admin -d market -v ON_ERROR_STOP=1`. Em Bash, use `docker compose exec -T db psql -X -U market_admin -d market -v ON_ERROR_STOP=1 < queries/13_running.sql`. Encerre com `docker compose down` para manter o volume.

## O que conferir

- Dos 100 mil pedidos de 2025, 90 mil foram pagos. O valor após descontos é R$ 89.065.782,70. A [reconciliação](queries/20_reconcile.sql) deve devolver zero linhas.
- Os 200 mil itens registram o preço negociado. Para comparar lojas, o [ranking](queries/12_ranking.sql) agrega o valor bruto de cada item. Para medir receita, a [consulta acumulada](queries/13_running.sql) soma cada pagamento uma única vez.
- Na disputa por uma unidade, [dois clientes concorrentes](tests/test_domain.py) iniciam transações independentes. O primeiro bloqueia a linha de estoque. O segundo reavalia a quantidade quando o bloqueio é liberado. Apenas uma compra gera pagamento.
- Na busca do produto 42, a mediana caiu de 12,215 ms para 0,027 ms com o índice invertido. Consulte [método, limites e planos](docs/performance.md) antes de comparar com outra máquina.

## Arquitetura

```mermaid
flowchart LR
    M[market.py] -->|migrações e carga| P[(PostgreSQL 18)]
    A[market_app] --> C[checkout]
    C -->|bloqueio e pagamento| P
    P --> L[stock_log]
    P --> V[sales e totals]
    V --> R[monthly]
    R --> H[Relatório HTML]
    B[market_bi] --> V
    B --> R
```

PostgreSQL concentra chaves, transações e análises. O Python coordena migrações com checksum, testes e exportações. O [diagrama ER](docs/model.md) explica a 3FN, a árvore de categorias e a escolha de armazenar o saldo. A carga usa séries e hashes determinísticos do próprio PostgreSQL. Todos os dados são sintéticos. O histórico anterior à carga não tem auditoria de movimentos. O saldo representa a posição após esse histórico.

## Alternativa sem Docker

Use PostgreSQL 18.7, Python 3.13 e uv 0.13.15. Em uma instância isolada, configure PGHOST, PGPORT, PGUSER e PGDATABASE=market. Configure autenticação via pgpass. O administrador precisa criar bancos e papéis. Execute `createdb market` uma vez e depois os comandos abaixo.

```sh
uv sync --frozen
uv run market.py seed
uv run scripts/report.py
uv run ruff check .
uv run ruff format --check .
uv run pytest -q --cov=market --cov-fail-under=70
```

Para instalar só o esquema, use `uv run market.py migrate`. Uma vez criada a amostra, `uv run scripts/benchmark.py` gera seis planos em benchmark/. Execute apenas em cópia isolada. A remoção temporária de índices exige bloqueios exclusivos.

## Testes e recuperação

```sh
docker compose run --rm lab -m pytest -q --cov=market --cov-fail-under=70
docker compose run --rm lab scripts/archive.py backups/demo.dump
docker compose run --rm lab scripts/archive.py backups/demo.dump --restore-into market_restore_demo
```

Na instalação nativa, troque `docker compose run --rm lab` por `uv run`. O utilitário exige os binários PostgreSQL no PATH. Ele recusa sobrescrever arquivos e bancos. Use um nome novo a cada execução. Em outro cluster, prepare os grupos market_app e market_bi antes da restauração. Não restaure arquivos de origem desconhecida.

O pytest cria e remove um banco de teste exclusivo. Na validação local, 35 testes passaram. A cobertura de 92,86% mede exclusivamente o executor Python market.py. O SQL é verificado pelo comportamento de constraints, gatilho, procedure, permissões e resultados das 20 consultas. O [workflow](.github/workflows/check.yml) inclui build, lint, relatório de cobertura, exportação e restauração em contêiner.

## Próximos passos

1. Registrar estornos parciais com uma chave de idempotência e testar a reconciliação do saldo.
2. Separar remessas por vendedor, medir atrasos por loja e impedir que a nova relação multiplique os pagamentos nos relatórios.

[João Pedro Neves de Siqueira](https://github.com/JoaoNevesdeSiqueira) · [Licença MIT](LICENSE) · [Histórico](CHANGELOG.md)

O projeto usa [PostgreSQL](https://www.postgresql.org/docs/18/), [Psycopg](https://www.psycopg.org/psycopg3/), [pytest](https://docs.pytest.org/), [Ruff](https://docs.astral.sh/ruff/) e [uv](https://docs.astral.sh/uv/).

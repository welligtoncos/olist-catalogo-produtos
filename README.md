# Olist Data Mesh — project-glue-4

Infraestrutura Terraform para o Data Lake Olist com zonas **raw**, **trusted** e **refined**, pipeline Glue orquestrado por workflow e consumo self-serve via Athena.

## Arquitetura

Visão completa da pipeline, zonas do Data Lake, regras de transformação e consumo.

```mermaid
flowchart TB
    subgraph INGEST["Ingestão de Origem"]
        CSV1["olist_products_dataset.csv"]
        CSV2["olist_order_items_dataset.csv"]
        CSV3["product_category_name_translation.csv"]
        UPLOAD_A["Opção A — Terraform upload_raw_data"]
        UPLOAD_B["Opção B — scripts/upload_raw.py"]
    end

    subgraph TF["Terraform infra/"]
        MOD_S3["module.s3"]
        MOD_IAM["module.iam"]
        MOD_GLUE["module.glue"]
        MOD_ATHENA["module.athena"]
    end

    subgraph S3["S3 olist-mesh-dev-data-lake"]
        direction TB
        RAW["RAW"]
        RAW_P["raw/products/"]
        RAW_O["raw/order_items/"]
        RAW_T["raw/category_translation/"]

        TRUSTED["TRUSTED"]
        TRU_P["trusted/products/ Parquet"]
        TRU_O["trusted/order_items/ Parquet"]
        TRU_C["trusted/catalogo/ Parquet por categoria_en"]

        REFINED["REFINED"]
        REF_C["refined/catalogo_360/"]

        AUX["Auxiliares"]
        SCRIPTS["scripts/glue/*.py"]
        TMP["tmp/"]
        ATH_RES["athena-results/"]
    end

    subgraph IAM["IAM Glue Role"]
        ROLE["olist-mesh-dev-glue-role"]
        POL_S3["S3 least-privilege no bucket"]
        POL_GLUE["Glue Catalog"]
        POL_LOGS["CloudWatch /aws-glue/*"]
    end

    subgraph GLUE["AWS Glue"]
        WF["Workflow pipeline-catalogo"]
        J1["ingest-products"]
        J2["ingest-order-items"]
        J3["catalog-product-dp"]
        CRAWLER["Crawler catalogo cron 06:00 UTC"]
        DB["database domain_comercial"]
        TBL["tabela dp_catalogo"]
    end

    subgraph ATHENA["Amazon Athena"]
        WG["Workgroup comercial SSE-S3"]
        Q1["top_categorias_volume"]
        Q2["ticket_medio_categoria"]
        Q3["produtos_pesados"]
        Q4["matriz_preco_categoria"]
    end

    CSV1 & CSV2 & CSV3 --> UPLOAD_A & UPLOAD_B
    UPLOAD_A & UPLOAD_B --> RAW_P & RAW_O & RAW_T

    MOD_S3 --> S3
    MOD_IAM --> IAM
    MOD_GLUE --> GLUE
    MOD_ATHENA --> ATHENA

    ROLE --> J1 & J2 & J3 & CRAWLER
    SCRIPTS -.-> J1 & J2 & J3

    RAW_P --> J1 --> TRU_P
    RAW_O --> J2 --> TRU_O
    TRU_P & TRU_O & RAW_T --> J3 --> TRU_C

    WF --> J1 --> J2 --> J3
    TRU_C --> CRAWLER --> DB --> TBL
    TBL --> Q1 & Q2 & Q3 & Q4
    WG --> ATH_RES
```

### Workflow Glue — triggers encadeados

```mermaid
stateDiagram-v2
    [*] --> trigger_start: Run Workflow
    trigger_start --> ingest_products: ON_DEMAND
    ingest_products --> trigger_products_done: SUCCEEDED
    trigger_products_done --> ingest_order_items: CONDITIONAL
    ingest_order_items --> trigger_items_done: SUCCEEDED
    trigger_items_done --> catalog_product_dp: CONDITIONAL
    catalog_product_dp --> crawler_catalogo: dados em trusted/catalogo/
    crawler_catalogo --> dp_catalogo: cataloga tabela
    dp_catalogo --> athena_queries: queries self-serve
```

### Regras de transformação

```mermaid
flowchart LR
    subgraph R1["ingest_products.py"]
        R1A["Lê CSV raw/products/"]
        R1B["Remove product_id nulo"]
        R1C["Adiciona ingestion_ts"]
        R1D["Parquet trusted/products/"]
        R1A --> R1B --> R1C --> R1D
    end

    subgraph R2["ingest_order_items.py"]
        R2A["Lê CSV raw/order_items/"]
        R2B["Remove order_id nulo e price menor igual 0"]
        R2C["Adiciona ingestion_ts"]
        R2D["Parquet trusted/order_items/"]
        R2A --> R2B --> R2C --> R2D
    end

    subgraph R3["catalog_product_dp.py"]
        R3A["JOIN products + order_items"]
        R3B["JOIN + translation"]
        R3C["GROUP BY product_id categoria_pt categoria_en peso_g"]
        R3D["AVG price e COUNT qtd_vendida"]
        R3E["Parquet particionado por categoria_en"]
        R3A --> R3B --> R3C --> R3D --> R3E
    end
```

## Ordem operacional

```
1. Upload CSVs (raw/)          ← Terraform ou upload_raw.py
2. Run Workflow Glue           ← ingest → ingest → catalog
3. Run Crawler                 ← cria dp_catalogo no Catalog
4. Queries Athena              ← named queries ou SQL livre
```

Sem o passo 3, o Athena retorna `TABLE_NOT_FOUND` — a tabela só existe após o crawler catalogar `trusted/catalogo/`.

```powershell
# Após o workflow Glue
aws glue start-crawler --name olist-mesh-dev-crawler-catalogo
```

## Schema do data product (`dp_catalogo`)

| Coluna | Origem / Regra |
|---|---|
| `product_id` | Chave do produto |
| `categoria_pt` | `product_category_name` |
| `categoria_en` | Tradução via CSV Olist |
| `peso_g` | `product_weight_g` |
| `preco_medio` | `AVG(price)` dos pedidos |
| `qtd_vendida` | `COUNT(*)` de itens vendidos |

## Segurança e governança

| Camada | Regra |
|---|---|
| **S3** | Versionamento ON · acesso público bloqueado · SSE AES256 |
| **IAM** | Least-privilege: S3 restrito ao bucket do projeto |
| **Tags** | `project`, `env`, `managed_by`, `domain=comercial`, `data_product=catalogo_produtos` |
| **Glue** | Versão 4.0 · role dedicada · scripts versionados via Terraform (`filemd5`) |
| **Crawler** | `table_prefix = dp_` · schedule diário 06:00 UTC |
| **Athena** | Workgroup `comercial` forçado · resultados criptografados SSE-S3 |

## Consultas Athena

1. Selecione o workgroup **`olist-mesh-dev-comercial`**
2. Database: **`domain_comercial`**
3. Use as saved queries ou execute SQL livre:

```sql
SELECT categoria_en, SUM(qtd_vendida) AS total_vendas
FROM domain_comercial.dp_catalogo
GROUP BY categoria_en
ORDER BY total_vendas DESC
LIMIT 10;
```

| Named Query | Descrição |
|---|---|
| `top_categorias_volume` | Top 10 categorias por volume |
| `ticket_medio_categoria` | Ticket médio por categoria |
| `produtos_pesados` | Produtos com `peso_g > 5000` |
| `matriz_preco_categoria` | Distribuição barato / médio / caro |

## Upload dos CSVs de origem (US-03)

Os três arquivos de origem devem estar em `infra/data/`:

| Arquivo local | Destino S3 | Tamanho esperado |
|---|---|---|
| `olist_products_dataset.csv` | `raw/products/olist_products_dataset.csv` | ~2 MB |
| `olist_order_items_dataset.csv` | `raw/order_items/olist_order_items_dataset.csv` | ~15–24 MB |
| `product_category_name_translation.csv` | `raw/category_translation/product_category_name_translation.csv` | ~3 KB |

### Opção A — Terraform (`upload_raw_data = true`) — dev

```hcl
# infra/terraform.tfvars
upload_raw_data = true
```

```powershell
cd infra
terraform apply -target="module.s3"
```

### Opção B — Script Python (`scripts/upload_raw.py`) — prod

```powershell
pip install -r scripts/requirements.txt
python scripts/upload_raw.py
```

| Ambiente | `upload_raw_data` | Método |
|---|---|---|
| `dev` | `true` | Opção A (Terraform) |
| `staging` / `prod` | `false` | Opção B (script) |

## Scripts Glue

Os jobs referenciam scripts em `s3://<bucket>/scripts/glue/`. Publicados via `aws_s3_object.glue_scripts` no módulo S3.

| Script | Job |
|---|---|
| `ingest_products.py` | Ingestão raw → trusted (products) |
| `ingest_order_items.py` | Ingestão raw → trusted (order_items) |
| `catalog_product_dp.py` | Data product catálogo em trusted/catalogo/ |

## Provisionamento

```powershell
cd infra
terraform init
terraform plan
terraform apply
```

## Estrutura do projeto

```
project-glue-4/
├── infra/                 # Root module Terraform
│   ├── data/              # CSVs de origem Olist
│   ├── scripts/glue/      # Scripts PySpark dos Glue Jobs
│   └── modules/
│       ├── s3/            # Data Lake + upload CSVs e scripts
│       ├── iam/           # Glue Role least-privilege
│       ├── glue/          # Jobs, crawler, workflow, database
│       └── athena/        # Workgroup + named queries
└── scripts/
    ├── upload_raw.py      # Upload prod (Opção B)
    └── requirements.txt
```

# Olist Data Mesh — project-glue-4

Infraestrutura Terraform para o Data Lake Olist com zonas raw, trusted e refined.

## Upload dos CSVs de origem (US-03)

Os três arquivos de origem devem estar em `infra/data/`:

| Arquivo local | Destino S3 | Tamanho esperado |
|---|---|---|
| `olist_products_dataset.csv` | `raw/products/olist_products_dataset.csv` | ~2 MB |
| `olist_order_items_dataset.csv` | `raw/order_items/olist_order_items_dataset.csv` | ~15–24 MB |
| `product_category_name_translation.csv` | `raw/category_translation/product_category_name_translation.csv` | ~3 KB |

### Opção A — Terraform (`upload_raw_data = true`) — **dev**

Use em ambientes de desenvolvimento com arquivos pequenos/médios versionados no repositório.

**Por quê:** o upload fica rastreável no state do Terraform, reproduzível com `terraform apply` e adequado para pipelines de dev sem dependências extras.

```hcl
# infra/terraform.tfvars
upload_raw_data = true
```

```powershell
cd infra
terraform apply -target="module.s3"
```

O Terraform calcula `etag` via `filemd5()` e recria o objeto apenas quando o arquivo local muda.

**Limitações:** arquivos grandes inflam o state, aumentam o tempo de `plan/apply` e não são ideais para produção.

### Opção B — Script Python (`scripts/upload_raw.py`) — **prod**

Use em produção ou quando os CSVs são grandes (>10 MB) ou vêm de fontes externas.

**Por quê:** upload via `boto3` é mais rápido, não polui o state do Terraform, exibe progresso em MB, valida MD5 pós-upload e gera `raw/manifest.json` com nome, tamanho e hash de cada arquivo.

```powershell
# Desabilite o upload via Terraform em prod
# infra/terraform.tfvars → upload_raw_data = false

pip install -r scripts/requirements.txt
python scripts/upload_raw.py
```

O script lê o bucket via `terraform output -json` e registra o manifest em `s3://<bucket>/raw/manifest.json`.

### Variável `upload_raw_data`

| Ambiente | Valor recomendado | Método |
|---|---|---|
| `dev` | `true` | Opção A (Terraform) |
| `staging` | `false` | Opção B (script) |
| `prod` | `false` | Opção B (script) |

## Scripts Glue

Os jobs referenciam scripts em `s3://<bucket>/scripts/glue/`. Os arquivos ficam versionados em `infra/scripts/glue/` e são publicados automaticamente pelo módulo S3 (`aws_s3_object.glue_scripts`).

| Script | Job |
|---|---|
| `ingest_products.py` | Ingestão raw → trusted (products) |
| `ingest_order_items.py` | Ingestão raw → trusted (order_items) |
| `catalog_product_dp.py` | Data product catálogo em trusted/catalogo/ |

## Estrutura do projeto

```
project-glue-4/
├── infra/                 # Root module Terraform
│   ├── data/              # CSVs de origem Olist
│   ├── scripts/glue/      # Scripts Python dos Glue Jobs
│   └── modules/
│       ├── s3/
│       ├── iam/
│       ├── glue/
│       └── athena/
└── scripts/
    ├── upload_raw.py      # Upload prod (Opção B)
    └── requirements.txt
```

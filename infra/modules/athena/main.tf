locals {
  tags = {
    project    = var.project
    env        = var.env
    managed_by = "terraform"
  }

  workgroup_name   = "${var.project}-${var.env}-comercial"
  athena_results   = "s3://${var.bucket_id}/athena-results/"
  catalog_table    = "${var.database_name}.dp_catalogo"
}

resource "aws_s3_object" "athena_results" {
  bucket  = var.bucket_id
  key     = "athena-results/"
  content = ""
  tags    = local.tags
}

resource "aws_athena_workgroup" "comercial" {
  name = local.workgroup_name

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = local.athena_results

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }
  }

  tags = local.tags
}

resource "aws_athena_named_query" "top_categorias_volume" {
  name        = "${var.project}-${var.env}-top-categorias-volume"
  workgroup   = aws_athena_workgroup.comercial.name
  database    = var.database_name
  description = "Top 10 categorias por volume de vendas."
  query       = <<-SQL
    SELECT categoria_en, SUM(qtd_vendida) AS total_vendas
    FROM ${local.catalog_table}
    GROUP BY categoria_en
    ORDER BY total_vendas DESC
    LIMIT 10
  SQL
}

resource "aws_athena_named_query" "ticket_medio_categoria" {
  name        = "${var.project}-${var.env}-ticket-medio-categoria"
  workgroup   = aws_athena_workgroup.comercial.name
  database    = var.database_name
  description = "Ticket médio por categoria em inglês."
  query       = <<-SQL
    SELECT categoria_en, ROUND(AVG(preco_medio), 2) AS ticket_medio
    FROM ${local.catalog_table}
    GROUP BY categoria_en
    ORDER BY ticket_medio DESC
  SQL
}

resource "aws_athena_named_query" "produtos_pesados" {
  name        = "${var.project}-${var.env}-produtos-pesados"
  workgroup   = aws_athena_workgroup.comercial.name
  database    = var.database_name
  description = "Produtos com peso acima de 5000g ordenados por vendas."
  query       = <<-SQL
    SELECT product_id, categoria_en, peso_g, qtd_vendida
    FROM ${local.catalog_table}
    WHERE peso_g > 5000
    ORDER BY qtd_vendida DESC
  SQL
}

resource "aws_athena_named_query" "matriz_preco_categoria" {
  name        = "${var.project}-${var.env}-matriz-preco-categoria"
  workgroup   = aws_athena_workgroup.comercial.name
  database    = var.database_name
  description = "Distribuição de produtos por faixa de preço e categoria."
  query       = <<-SQL
    SELECT categoria_en,
      COUNT(CASE WHEN preco_medio < 50 THEN 1 END) AS barato,
      COUNT(CASE WHEN preco_medio BETWEEN 50 AND 200 THEN 1 END) AS medio,
      COUNT(CASE WHEN preco_medio > 200 THEN 1 END) AS caro
    FROM ${local.catalog_table}
    GROUP BY categoria_en
  SQL
}

locals {
  job_ingest_products    = "${var.project}-${var.env}-ingest-products"
  job_ingest_order_items = "${var.project}-${var.env}-ingest-order-items"
  job_catalog_product_dp = "${var.project}-${var.env}-catalog-product-dp"
  crawler_name           = "${var.project}-${var.env}-crawler-catalogo"
  workflow_name          = "${var.project}-${var.env}-pipeline-catalogo"
}

resource "aws_glue_catalog_database" "domain_comercial" {
  name        = "domain_comercial"
  description = "Data products do domínio comercial — Olist"
}

resource "aws_glue_job" "ingest_products" {
  name              = local.job_ingest_products
  role_arn          = var.glue_role_arn
  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2

  command {
    name            = "glueetl"
    script_location = "s3://${var.bucket_id}/scripts/glue/ingest_products.py"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"   = "python"
    "--TempDir"        = "s3://${var.bucket_id}/tmp/"
    "--enable-metrics" = ""
    "--INPUT_PATH"     = "s3://${var.bucket_id}/raw/products/"
    "--OUTPUT_PATH"    = "s3://${var.bucket_id}/trusted/products/"
  }
}

resource "aws_glue_job" "ingest_order_items" {
  name              = local.job_ingest_order_items
  role_arn          = var.glue_role_arn
  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2

  command {
    name            = "glueetl"
    script_location = "s3://${var.bucket_id}/scripts/glue/ingest_order_items.py"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"   = "python"
    "--TempDir"        = "s3://${var.bucket_id}/tmp/"
    "--enable-metrics" = ""
    "--INPUT_PATH"     = "s3://${var.bucket_id}/raw/order_items/"
    "--OUTPUT_PATH"    = "s3://${var.bucket_id}/trusted/order_items/"
  }
}

resource "aws_glue_job" "catalog_product_dp" {
  name              = local.job_catalog_product_dp
  role_arn          = var.glue_role_arn
  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2

  command {
    name            = "glueetl"
    script_location = "s3://${var.bucket_id}/scripts/glue/catalog_product_dp.py"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"        = "python"
    "--TempDir"             = "s3://${var.bucket_id}/tmp/"
    "--enable-metrics"      = ""
    "--INPUT_PRODUCTS"      = "s3://${var.bucket_id}/trusted/products/"
    "--INPUT_ORDER_ITEMS"   = "s3://${var.bucket_id}/trusted/order_items/"
    "--INPUT_TRANSLATION"   = "s3://${var.bucket_id}/raw/category_translation/"
    "--OUTPUT_PATH"         = "s3://${var.bucket_id}/trusted/catalogo/"
  }
}

resource "aws_glue_crawler" "catalogo" {
  name          = local.crawler_name
  role          = var.glue_role_arn
  database_name = aws_glue_catalog_database.domain_comercial.name
  table_prefix  = "dp_"
  schedule      = "cron(0 6 * * ? *)"

  s3_target {
    path = "s3://${var.bucket_id}/trusted/catalogo/"
  }
}

resource "aws_glue_workflow" "pipeline_catalogo" {
  name = local.workflow_name
}

resource "aws_glue_trigger" "trigger_start" {
  name          = "${var.project}-${var.env}-trigger-start"
  type          = "ON_DEMAND"
  workflow_name = aws_glue_workflow.pipeline_catalogo.name

  actions {
    job_name = aws_glue_job.ingest_products.name
  }
}

resource "aws_glue_trigger" "trigger_products_done" {
  name          = "${var.project}-${var.env}-trigger-products-done"
  type          = "CONDITIONAL"
  workflow_name = aws_glue_workflow.pipeline_catalogo.name

  predicate {
    conditions {
      job_name = aws_glue_job.ingest_products.name
      state    = "SUCCEEDED"
    }
  }

  actions {
    job_name = aws_glue_job.ingest_order_items.name
  }
}

resource "aws_glue_trigger" "trigger_items_done" {
  name          = "${var.project}-${var.env}-trigger-items-done"
  type          = "CONDITIONAL"
  workflow_name = aws_glue_workflow.pipeline_catalogo.name

  predicate {
    conditions {
      job_name = aws_glue_job.ingest_order_items.name
      state    = "SUCCEEDED"
    }
  }

  actions {
    job_name = aws_glue_job.catalog_product_dp.name
  }
}

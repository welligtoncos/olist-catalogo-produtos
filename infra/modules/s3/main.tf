locals {
  bucket_name = "${var.project}-${var.env}-data-lake"

  default_tags = {
    domain       = "comercial"
    data_product = "catalogo_produtos"
    managed_by   = "terraform"
    env          = var.env
  }

  data_lake_prefixes = [
    "raw/products/",
    "raw/order_items/",
    "raw/category_translation/",
    "trusted/products/",
    "trusted/order_items/",
    "trusted/catalogo/",
    "refined/catalogo_360/",
    "scripts/glue/",
    "tmp/",
  ]

  glue_script_files = {
    ingest_products = {
      key    = "scripts/glue/ingest_products.py"
      source = "${path.module}/../../scripts/glue/ingest_products.py"
    }
    ingest_order_items = {
      key    = "scripts/glue/ingest_order_items.py"
      source = "${path.module}/../../scripts/glue/ingest_order_items.py"
    }
    catalog_product_dp = {
      key    = "scripts/glue/catalog_product_dp.py"
      source = "${path.module}/../../scripts/glue/catalog_product_dp.py"
    }
  }

  raw_csv_files = var.upload_raw_data ? {
    products_csv = {
      key    = "raw/products/olist_products_dataset.csv"
      source = "${path.module}/../../data/olist_products_dataset.csv"
    }
    order_items_csv = {
      key    = "raw/order_items/olist_order_items_dataset.csv"
      source = "${path.module}/../../data/olist_order_items_dataset.csv"
    }
    category_translation_csv = {
      key    = "raw/category_translation/product_category_name_translation.csv"
      source = "${path.module}/../../data/product_category_name_translation.csv"
    }
  } : {}
}

resource "aws_s3_bucket" "data_lake" {
  bucket        = local.bucket_name
  force_destroy = false
  tags          = local.default_tags
}

resource "aws_s3_bucket_versioning" "data_lake" {
  bucket = aws_s3_bucket.data_lake.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "data_lake" {
  bucket = aws_s3_bucket.data_lake.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data_lake" {
  bucket = aws_s3_bucket.data_lake.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_object" "data_lake_prefixes" {
  for_each = toset(local.data_lake_prefixes)

  bucket  = aws_s3_bucket.data_lake.id
  key     = each.value
  content = ""
  tags    = local.default_tags
}

resource "aws_s3_object" "raw_csv_uploads" {
  for_each = local.raw_csv_files

  bucket = aws_s3_bucket.data_lake.id
  key    = each.value.key
  source = each.value.source
  etag   = filemd5(each.value.source)
  tags   = local.default_tags
}

resource "aws_s3_object" "glue_scripts" {
  for_each = local.glue_script_files

  bucket       = aws_s3_bucket.data_lake.id
  key          = each.value.key
  source       = each.value.source
  etag         = filemd5(each.value.source)
  content_type = "text/x-python"
  tags         = local.default_tags
}

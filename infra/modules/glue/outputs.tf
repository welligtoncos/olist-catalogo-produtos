output "job_names" {
  description = "Names of the created Glue jobs."
  value = [
    aws_glue_job.ingest_products.name,
    aws_glue_job.ingest_order_items.name,
    aws_glue_job.catalog_product_dp.name,
  ]
}

output "crawler_name" {
  description = "Name of the Glue crawler."
  value       = aws_glue_crawler.catalogo.name
}

output "database_name" {
  description = "Name of the Glue Data Catalog database."
  value       = aws_glue_catalog_database.domain_comercial.name
}

output "workflow_name" {
  description = "Name of the Glue workflow for the catalog pipeline."
  value       = aws_glue_workflow.pipeline_catalogo.name
}

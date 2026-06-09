output "job_names" {
  description = "Names of the created Glue jobs."
  value       = [for job in aws_glue_job.this : job.name]
}

output "crawler_name" {
  description = "Name of the Glue crawler."
  value       = aws_glue_crawler.this.name
}

output "database_name" {
  description = "Name of the Glue Data Catalog database."
  value       = aws_glue_catalog_database.this.name
}

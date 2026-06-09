output "bucket_name" {
  description = "Name of the S3 data lake bucket."
  value       = module.s3.bucket_id
}

output "glue_role_arn" {
  description = "ARN of the IAM role used by Glue jobs and crawlers."
  value       = module.iam.role_arn
}

output "database_name" {
  description = "Name of the Glue Data Catalog database."
  value       = module.glue.database_name
}

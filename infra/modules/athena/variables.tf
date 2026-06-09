variable "project" {
  description = "Project name used for Athena resource naming."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "bucket_id" {
  description = "ID (name) of the S3 data lake bucket for Athena query results."
  type        = string
}

variable "database_name" {
  description = "Glue Data Catalog database used by Athena named queries."
  type        = string
}

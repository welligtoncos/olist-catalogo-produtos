variable "project" {
  description = "Project name used for Glue resource naming."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "glue_role_arn" {
  description = "ARN of the IAM role assigned to Glue jobs and crawlers."
  type        = string
}

variable "bucket_id" {
  description = "ID (name) of the S3 data lake bucket."
  type        = string
}

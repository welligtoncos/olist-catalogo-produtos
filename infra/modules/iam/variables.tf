variable "project" {
  description = "Project name used for IAM resource naming."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "bucket_arn" {
  description = "ARN of the S3 data lake bucket the Glue role can access."
  type        = string
}

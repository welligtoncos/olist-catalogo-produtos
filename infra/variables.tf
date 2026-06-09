variable "project" {
  description = "Project name used for resource naming and tagging."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "region" {
  description = "AWS region where resources will be provisioned."
  type        = string
}

variable "account_id" {
  description = "AWS account ID used for ARN construction and cross-account references."
  type        = string
}

variable "tags" {
  description = "Default tags applied to all resources."
  type        = map(string)
  default     = {}
}

variable "upload_raw_data" {
  description = "Upload Olist CSV files to S3 raw zone via Terraform. Enable in dev; use scripts/upload_raw.py in prod."
  type        = bool
  default     = false
}

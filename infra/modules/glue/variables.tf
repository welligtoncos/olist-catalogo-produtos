variable "job_names" {
  description = "List of Glue job names to create."
  type        = list(string)
}

variable "s3_paths" {
  description = "S3 paths to crawl and use as data sources."
  type        = list(string)
}

variable "iam_role_arn" {
  description = "ARN of the IAM role assigned to Glue jobs and crawlers."
  type        = string
}

variable "database_name" {
  description = "Name of the Glue Data Catalog database."
  type        = string
}

variable "tags" {
  description = "Tags to apply to Glue resources."
  type        = map(string)
  default     = {}
}

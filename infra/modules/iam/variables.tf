variable "role_name" {
  description = "Name of the IAM role for Glue."
  type        = string
}

variable "bucket_arn" {
  description = "ARN of the S3 bucket the role needs access to."
  type        = string
}

variable "tags" {
  description = "Tags to apply to IAM resources."
  type        = map(string)
  default     = {}
}

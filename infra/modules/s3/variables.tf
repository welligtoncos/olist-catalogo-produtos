variable "project" {
  description = "Project name used for bucket naming."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "upload_raw_data" {
  description = "When true, uploads local Olist CSV files to the raw zone via Terraform (dev only)."
  type        = bool
  default     = false
}

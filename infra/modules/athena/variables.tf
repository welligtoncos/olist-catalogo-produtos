variable "workgroup_name" {
  description = "Name of the Athena workgroup."
  type        = string
}

variable "database_name" {
  description = "Glue Data Catalog database used by Athena queries."
  type        = string
}

variable "s3_output_path" {
  description = "S3 path where Athena query results are stored."
  type        = string
}

variable "tags" {
  description = "Tags to apply to Athena resources."
  type        = map(string)
  default     = {}
}

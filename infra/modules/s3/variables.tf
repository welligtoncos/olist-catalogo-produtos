variable "project" {
  description = "Project name used for bucket naming."
  type        = string
}

variable "env" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

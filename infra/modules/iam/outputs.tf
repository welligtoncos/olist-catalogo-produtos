output "role_arn" {
  description = "ARN of the Glue IAM role."
  value       = aws_iam_role.this.arn
}

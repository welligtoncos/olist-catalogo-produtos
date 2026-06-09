resource "aws_athena_workgroup" "this" {
  name = var.workgroup_name

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = var.s3_output_path
    }
  }

  tags = var.tags
}

resource "aws_athena_named_query" "sample" {
  name          = "${var.workgroup_name}-sample-query"
  workgroup     = aws_athena_workgroup.this.name
  database      = var.database_name
  query         = "SELECT 1"
  description   = "Sample query for the ${var.workgroup_name} workgroup."
}

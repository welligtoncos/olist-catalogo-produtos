resource "aws_glue_catalog_database" "this" {
  name = var.database_name
  tags = var.tags
}

resource "aws_glue_crawler" "this" {
  name          = "${var.database_name}-crawler"
  role          = var.iam_role_arn
  database_name = aws_glue_catalog_database.this.name

  dynamic "s3_target" {
    for_each = var.s3_paths
    content {
      path = s3_target.value
    }
  }

  tags = var.tags
}

resource "aws_glue_job" "this" {
  for_each = toset(var.job_names)

  name     = each.value
  role_arn = var.iam_role_arn

  command {
    name            = "glueetl"
    script_location = "s3://${replace(var.s3_paths[0], "s3://", "")}scripts/${each.value}.py"
    python_version  = "3"
  }

  glue_version      = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
    "--TempDir"                          = replace(var.s3_paths[0], "/raw/", "/temp/")
  }

  tags = var.tags
}

resource "aws_glue_workflow" "this" {
  name = "${var.database_name}-workflow"
  tags = var.tags
}

locals {
  default_tags = merge(
    {
      project    = var.project
      env        = var.env
      managed_by = "terraform"
    },
    var.tags
  )

  bucket_name   = "${var.project}-${var.env}-data-lake"
  role_name     = "${var.project}-${var.env}-glue-role"
  database_name = "${var.project}_${var.env}_catalog"
  workgroup_name = "${var.project}-${var.env}-athena"
}

module "s3" {
  source = "./modules/s3"

  bucket_name = local.bucket_name
  tags        = local.default_tags
}

module "iam" {
  source = "./modules/iam"

  role_name  = local.role_name
  bucket_arn = module.s3.bucket_arn
  tags       = local.default_tags
}

module "glue" {
  source = "./modules/glue"

  job_names      = ["${var.project}-${var.env}-etl-job"]
  s3_paths       = ["s3://${module.s3.bucket_id}/raw/"]
  iam_role_arn   = module.iam.role_arn
  database_name  = local.database_name
  tags           = local.default_tags

  depends_on = [module.s3, module.iam]
}

module "athena" {
  source = "./modules/athena"

  workgroup_name  = local.workgroup_name
  database_name   = module.glue.database_name
  s3_output_path  = "s3://${module.s3.bucket_id}/athena-results/"
  tags            = local.default_tags

  depends_on = [module.s3, module.glue]
}

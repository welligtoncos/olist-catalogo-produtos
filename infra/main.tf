locals {
  default_tags = merge(
    {
      project    = var.project
      env        = var.env
      managed_by = "terraform"
    },
    var.tags
  )

}

module "s3" {
  source = "./modules/s3"

  project         = var.project
  env             = var.env
  upload_raw_data = var.upload_raw_data
}

module "iam" {
  source = "./modules/iam"

  project    = var.project
  env        = var.env
  bucket_arn = module.s3.bucket_arn
}

module "glue" {
  source = "./modules/glue"

  project       = var.project
  env           = var.env
  glue_role_arn = module.iam.role_arn
  bucket_id     = module.s3.bucket_id

  depends_on = [module.s3, module.iam]
}

module "athena" {
  source = "./modules/athena"

  project       = var.project
  env           = var.env
  bucket_id     = module.s3.bucket_id
  database_name = module.glue.database_name

  depends_on = [module.s3, module.glue]
}

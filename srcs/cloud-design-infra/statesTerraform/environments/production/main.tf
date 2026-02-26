module "s3_backend" {
  source      = "../../modules/s3_backend"
  env         = "production"
  bucket_name = "cloud-design-ssm-2026"
  region      = "us-east-1"
}
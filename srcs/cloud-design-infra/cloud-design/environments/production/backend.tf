terraform {
  backend "s3" {
    bucket       = "production-cloud-design-ssm-2026"
    key          = "cloud-design/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
   
  }
}

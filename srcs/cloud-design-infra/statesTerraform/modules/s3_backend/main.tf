locals {
  bucket_full_name = "${var.env}-${var.bucket_name}"
}

resource "aws_s3_bucket" "tf_state" {
  bucket = local.bucket_full_name

  tags = {
    Name        = "${var.env}-cloud-design-tf-state"
    Environment = var.env
  }

  force_destroy = true
}

resource "aws_s3_bucket_versioning" "tf_state_versioning" {
  bucket = aws_s3_bucket.tf_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_kms_key" "ourkey" {
  description             = "This key is used to encrypt ${var.env} bucket objects"
  deletion_window_in_days = 10

  tags = {
    Name        = "${var.env}-tf-state-key"
    Environment = var.env
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state_sse" {
  bucket = aws_s3_bucket.tf_state.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.ourkey.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tf_state_public_block" {
  bucket = aws_s3_bucket.tf_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
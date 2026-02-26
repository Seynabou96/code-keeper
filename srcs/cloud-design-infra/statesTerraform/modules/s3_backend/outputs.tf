output "bucket_id" {
  description = "The ID of the S3 bucket"
  value       = aws_s3_bucket.tf_state.id
}

output "bucket_arn" {
  description = "The ARN of the S3 bucket"
  value       = aws_s3_bucket.tf_state.arn
}

output "kms_key_id" {
  description = "The ID of the KMS key"
  value       = aws_kms_key.ourkey.id
}
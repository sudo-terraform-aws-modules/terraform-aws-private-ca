output "distribution_id" {
  description = "CloudFront distribution ID."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "CloudFront distribution ARN."
  value       = aws_cloudfront_distribution.this.arn
}

output "distribution_domain_name" {
  description = "CloudFront domain name; point cname here when not using route53_zone_id."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "bucket_policy_json" {
  description = "Bucket policy statement granting this distribution read access. Pass it to crl_bucket_additional_policy_json of the root module."
  value       = data.aws_iam_policy_document.bucket.json
}

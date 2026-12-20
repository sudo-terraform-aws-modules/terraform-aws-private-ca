output "root_ca_arn" {
  description = "Root CA ARN."
  value       = module.root.arn
}

output "issuing_ca_arn" {
  description = "Issuing CA ARN."
  value       = module.issuing.arn
}

output "issuing_ca_status" {
  description = "Issuing CA status; ACTIVE after a successful apply."
  value       = module.issuing.status
}

output "crl_urls" {
  description = "CRL URLs of both CAs."
  value       = { root = module.root.crl_url, issuing = module.issuing.crl_url }
}

output "crl_object_keys" {
  description = "S3 keys of the published CRLs."
  value       = { root = module.root.crl_object_key, issuing = module.issuing.crl_object_key }
}

output "crl_bucket_name" {
  description = "Shared CRL bucket."
  value       = module.root.crl_bucket_name
}

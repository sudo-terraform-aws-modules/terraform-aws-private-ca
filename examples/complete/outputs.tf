output "root_ca_arn" {
  description = "Root CA ARN in account A."
  value       = module.root.arn
}

output "issuing_ca_arn" {
  description = "Issuing CA ARN in account B."
  value       = module.issuing.arn
}

output "issuing_ca_not_after" {
  description = "Expiry of the issuing CA certificate."
  value       = module.issuing.not_after
}

output "ram_share_arn" {
  description = "RAM share of the issuing CA."
  value       = module.issuing.ram_share_arn
}

output "crl_urls" {
  description = "CRL URLs."
  value       = { root = module.root.crl_url, issuing = module.issuing.crl_url }
}

output "ocsp_url" {
  description = "OCSP URL of the issuing CA."
  value       = module.issuing.ocsp_url
}

output "issuer_policy_arn" {
  description = "IAM policy for issuer roles in account B."
  value       = aws_iam_policy.issuer.arn
}

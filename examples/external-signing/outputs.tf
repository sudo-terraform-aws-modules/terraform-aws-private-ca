output "csr" {
  description = "CSR to sign at the offline root ceremony."
  value       = module.issuing.csr
}

output "status" {
  description = "PENDING_CERTIFICATE after phase 1, ACTIVE after phase 2."
  value       = module.issuing.status
}

output "crl_bucket_name" {
  description = "CRL bucket; serve it through modules/crl-distribution or your own CDN."
  value       = module.issuing.crl_bucket_name
}

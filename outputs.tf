output "arn" {
  description = "ARN of the certificate authority."
  value       = aws_acmpca_certificate_authority.this.arn
}

output "id" {
  description = "ID of the certificate authority (the last segment of the ARN, also the CRL file name)."
  value       = local.ca_id
}

output "type" {
  description = "CA type, ROOT or SUBORDINATE."
  value       = var.type
}

output "signing_algorithm" {
  description = "Signing algorithm of this CA. Pass it as parent_signing_algorithm to the module call of each child CA."
  value       = local.signing_algorithm
}

output "csr" {
  description = "PEM certificate signing request of the CA. Hand this to the external signer in external mode."
  value       = aws_acmpca_certificate_authority.this.certificate_signing_request
}

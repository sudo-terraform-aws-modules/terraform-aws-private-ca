output "arn" {
  description = "ARN of the certificate authority."
  value       = aws_acmpca_certificate_authority.this.arn
}

output "id" {
  description = "ID of the certificate authority (the last segment of the ARN, also the CRL file name)."
  value       = local.ca_id
}

output "status" {
  description = "CA status read after any install in this apply: PENDING_CERTIFICATE until a certificate is installed, then ACTIVE or DISABLED."
  value       = data.aws_acmpca_certificate_authority.this.status
}

output "type" {
  description = "CA type, ROOT or SUBORDINATE."
  value       = var.type
}

output "signing_algorithm" {
  description = "Signing algorithm of this CA. Pass it as parent_signing_algorithm to the module call of each child CA."
  value       = local.signing_algorithm
}

output "signing_mode" {
  description = "Resolved signing mode: self, parent or external."
  value       = local.signing_mode
}

output "certificate" {
  description = "PEM CA certificate, or null before install."
  value       = try(data.aws_acmpca_certificate_authority.this.certificate, null)
}

output "certificate_chain" {
  description = "PEM chain above this CA, or null for a root or before install."
  value       = try(data.aws_acmpca_certificate_authority.this.certificate_chain, null)
}

output "csr" {
  description = "PEM certificate signing request of the CA. Hand this to the external signer in external mode."
  value       = aws_acmpca_certificate_authority.this.certificate_signing_request
}

output "not_before" {
  description = "Start of validity of the installed CA certificate."
  value       = try(data.aws_acmpca_certificate_authority.this.not_before, null)
}

output "not_after" {
  description = "End of validity of the installed CA certificate. Nothing alarms on this natively; monitor it (see README)."
  value       = try(data.aws_acmpca_certificate_authority.this.not_after, null)
}

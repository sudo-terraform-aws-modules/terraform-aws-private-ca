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

output "crl_url" {
  description = "CRL distribution point URL written into issued certificates, or null when CRL is off."
  value       = var.crl_enabled ? "http://${var.crl_custom_cname}/${local.crl_path}/${local.ca_id}.crl" : null
}

output "crl_object_key" {
  description = "S3 key AWS Private CA publishes the CRL to, or null when CRL is off."
  value       = var.crl_enabled ? "${local.crl_path}/${local.ca_id}.crl" : null
}

# Routed through the bucket policy so a CA that reuses this bucket waits for the policy.
output "crl_bucket_name" {
  description = "CRL bucket name, or null when CRL is off. Known only after the bucket policy exists when the module creates the bucket."
  value       = var.crl_enabled ? try(aws_s3_bucket_policy.crl[0].bucket, local.crl_bucket_name) : null
}

output "crl_bucket_arn" {
  description = "CRL bucket ARN, or null when CRL is off."
  value       = var.crl_enabled ? local.crl_bucket_arn : null
}

output "crl_bucket_regional_domain_name" {
  description = "Regional domain name of the module-created CRL bucket, for a CDN origin, or null when not created."
  value       = try(aws_s3_bucket.crl[0].bucket_regional_domain_name, null)
}

output "crl_bucket_policy_json" {
  description = "Bucket policy the CRL bucket needs. Apply it yourself when using an existing bucket (crl_create_bucket = false)."
  value       = data.aws_iam_policy_document.crl_bucket.json
}

output "ocsp_url" {
  description = "OCSP URL written into issued certificates, or null when OCSP is off."
  value       = var.ocsp_enabled ? "http://${coalesce(var.ocsp_custom_cname, local.ocsp_responder_hostname)}" : null
}

output "ocsp_responder_hostname" {
  description = "AWS-managed OCSP responder hostname that ocsp_custom_cname must resolve to."
  value       = local.ocsp_responder_hostname
}

output "ram_share_arn" {
  description = "ARN of the RAM resource share, or null when not shared through RAM."
  value       = try(aws_ram_resource_share.this[0].arn, null)
}

output "template_arns" {
  description = "Map of AWS Private CA template names to ARNs for the current partition."
  value       = local.template_arns
}

output "issuer_policy_json" {
  description = "Least-privilege IAM policy for roles that issue certificates, limited to issuer_template_names."
  value       = data.aws_iam_policy_document.issuer.json
}

output "revoker_policy_json" {
  description = "Least-privilege IAM policy for roles that revoke certificates."
  value       = data.aws_iam_policy_document.revoker.json
}

output "read_only_policy_json" {
  description = "Read-only IAM policy for the CA."
  value       = data.aws_iam_policy_document.read_only.json
}

output "audit_report_bucket_name" {
  description = "Audit report bucket name, or null when not created."
  value       = try(aws_s3_bucket.audit[0].id, null)
}

output "alarm_arns" {
  description = "ARNs of the CloudWatch alarms created, keyed by alarm."
  value = {
    misconfigured_crl_bucket = try(aws_cloudwatch_metric_alarm.misconfigured_crl_bucket[0].arn, null)
    crl_not_generated        = try(aws_cloudwatch_metric_alarm.crl_not_generated[0].arn, null)
  }
}

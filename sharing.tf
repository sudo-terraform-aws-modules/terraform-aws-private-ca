locals {
  ram_permission_arns = coalesce(
    var.ram_permission_arns,
    ["arn:${local.partition}:ram::aws:permission/AWSRAMBlankEndEntityCertificateAPICSRPassthroughIssuanceCertificateAuthority"],
  )
}

resource "aws_ram_resource_share" "this" {
  count = var.ram_share_enabled ? 1 : 0

  name                      = "${var.name}-pca"
  allow_external_principals = false
  permission_arns           = local.ram_permission_arns

  tags = local.tags
}

resource "aws_ram_resource_association" "this" {
  count = var.ram_share_enabled ? 1 : 0

  resource_share_arn = aws_ram_resource_share.this[0].arn
  resource_arn       = aws_acmpca_certificate_authority.this.arn
}

resource "aws_ram_principal_association" "this" {
  for_each = var.ram_share_enabled ? var.ram_principals : {}

  resource_share_arn = aws_ram_resource_share.this[0].arn
  principal          = each.value
}

resource "aws_acmpca_policy" "this" {
  count = var.resource_policy_enabled ? 1 : 0

  resource_arn = aws_acmpca_certificate_authority.this.arn
  policy       = var.resource_policy

  # Checked here, not on the CA: a policy naming the CA ARN would otherwise be a cycle.
  lifecycle {
    precondition {
      condition     = var.resource_policy != null
      error_message = "resource_policy is required when resource_policy_enabled is true."
    }
  }
}

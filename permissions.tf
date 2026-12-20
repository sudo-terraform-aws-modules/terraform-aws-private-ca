# Same-account only: ACM in a consumer account renewing through a RAM-shared CA is
# governed by the RAM permission, not by this grant.
resource "aws_acmpca_permission" "acm" {
  count = var.acm_renewal_permission_enabled ? 1 : 0

  certificate_authority_arn = aws_acmpca_certificate_authority.this.arn
  principal                 = "acm.amazonaws.com"
  actions                   = ["IssueCertificate", "GetCertificate", "ListPermissions"]
  source_account            = local.account_id
}

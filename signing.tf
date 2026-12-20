resource "aws_acmpca_certificate" "self_signed" {
  count = local.signing_mode == "self" ? 1 : 0

  certificate_authority_arn   = aws_acmpca_certificate_authority.this.arn
  certificate_signing_request = aws_acmpca_certificate_authority.this.certificate_signing_request
  signing_algorithm           = local.signing_algorithm
  template_arn                = local.template_arns["RootCACertificate/V1"]

  validity {
    type  = local.validity.type
    value = local.validity.value
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Destroying this resource revokes the certificate in the parent's CRL. See the README
# renewal runbook before changing validity.
resource "aws_acmpca_certificate" "issued_by_parent" {
  count    = local.signing_mode == "parent" ? 1 : 0
  provider = aws.issuer

  certificate_authority_arn   = var.parent_ca_arn
  certificate_signing_request = aws_acmpca_certificate_authority.this.certificate_signing_request
  signing_algorithm           = var.parent_signing_algorithm
  template_arn                = local.template_arns["SubordinateCACertificate_PathLen${var.path_length}/V1"]

  validity {
    type  = local.validity.type
    value = local.validity.value
  }

  lifecycle {
    create_before_destroy = true
  }
}

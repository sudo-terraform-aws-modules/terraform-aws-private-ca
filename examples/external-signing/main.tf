provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]
}

# Phase 1: apply with certificate and certificate_chain unset. The CA stays in
# PENDING_CERTIFICATE; take the csr output to the offline root ceremony.
# Phase 2: set both variables to the signed certificate and the offline root chain and
# apply again to install them.
module "issuing" {
  source = "../.."

  providers = { aws.issuer = aws }

  name          = "${var.name_prefix}-issuing-g1"
  type          = "SUBORDINATE"
  signing_mode  = "external"
  key_algorithm = "RSA_3072"
  subject = {
    common_name         = "${var.organization} Issuing CA G1"
    organization        = var.organization
    organizational_unit = "PKI"
    country             = var.country
  }

  certificate       = var.certificate
  certificate_chain = var.certificate_chain

  crl_custom_cname = var.crl_custom_cname
}

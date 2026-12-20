provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]
}

locals {
  crl_cname = "crl.${var.domain_name}"
}

# One CRL bucket and distribution serve every CA in this account; each CA publishes its
# own <ca-id>.crl object.
module "root" {
  source = "../.."

  providers = { aws.issuer = aws }

  name          = "${var.name_prefix}-root-g1"
  type          = "ROOT"
  key_algorithm = "EC_secp384r1"
  subject = {
    common_name  = "${var.organization} Root CA G1"
    organization = var.organization
    country      = var.country
  }

  crl_custom_cname                  = local.crl_cname
  crl_bucket_additional_policy_json = module.crl_distribution.bucket_policy_json
  crl_bucket_force_destroy          = true
  permanent_deletion_time_in_days   = 7
}

module "crl_distribution" {
  source = "../../modules/crl-distribution"

  name                        = "${var.name_prefix}-pki"
  cname                       = local.crl_cname
  bucket_arn                  = module.root.crl_bucket_arn
  bucket_regional_domain_name = module.root.crl_bucket_regional_domain_name
  acm_certificate_arn         = var.cloudfront_certificate_arn
  create_route53_records      = true
  route53_zone_id             = var.route53_zone_id
}

module "issuing" {
  source = "../.."

  providers = { aws.issuer = aws }

  name          = "${var.name_prefix}-issuing-g1"
  type          = "SUBORDINATE"
  key_algorithm = "EC_prime256v1"
  subject = {
    common_name  = "${var.organization} Issuing CA G1"
    organization = var.organization
    country      = var.country
  }

  parent_ca_arn            = module.root.arn
  parent_signing_algorithm = module.root.signing_algorithm
  path_length              = 0

  crl_custom_cname   = local.crl_cname
  crl_create_bucket  = false
  crl_s3_bucket_name = module.root.crl_bucket_name

  acm_renewal_permission_enabled  = true
  permanent_deletion_time_in_days = 7
}

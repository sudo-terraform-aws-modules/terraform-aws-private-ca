# Account A holds the root; account B holds the issuing CA and shares it with an OU.
provider "aws" {
  alias               = "root"
  region              = var.region
  allowed_account_ids = [var.root_account_id]

  assume_role {
    role_arn = var.root_account_role_arn
  }
}

provider "aws" {
  region              = var.region
  allowed_account_ids = [var.issuing_account_id]
}

module "root" {
  source = "../.."

  providers = {
    aws        = aws.root
    aws.issuer = aws.root
  }

  name          = "${var.name_prefix}-root-g1"
  type          = "ROOT"
  key_algorithm = "RSA_4096"
  subject = {
    common_name         = "${var.organization} Root CA G1"
    organization        = var.organization
    organizational_unit = "PKI"
    country             = var.country
    state               = var.state
    locality            = var.locality
  }
  validity = { type = "YEARS", value = "20" }

  crl_custom_cname                  = "crl-root.${var.domain_name}"
  crl_expiration_in_days            = 30
  crl_bucket_additional_policy_json = module.root_crl_distribution.bucket_policy_json
  alarm_sns_topic_arn               = var.root_alarm_sns_topic_arn

  tags = var.tags
}

module "root_crl_distribution" {
  source = "../../modules/crl-distribution"

  providers = { aws = aws.root }

  name                        = "${var.name_prefix}-root-crl"
  cname                       = "crl-root.${var.domain_name}"
  bucket_arn                  = module.root.crl_bucket_arn
  bucket_regional_domain_name = module.root.crl_bucket_regional_domain_name
  acm_certificate_arn         = var.root_cloudfront_certificate_arn
  create_route53_records      = var.root_account_route53_zone_id != null
  route53_zone_id             = var.root_account_route53_zone_id

  tags = var.tags
}

module "issuing" {
  source = "../.."

  providers = {
    aws        = aws
    aws.issuer = aws.root
  }

  name          = "${var.name_prefix}-issuing-g1"
  type          = "SUBORDINATE"
  key_algorithm = "EC_secp384r1"
  subject = {
    common_name         = "${var.organization} Issuing CA G1"
    organization        = var.organization
    organizational_unit = "PKI"
    country             = var.country
    state               = var.state
    locality            = var.locality
  }
  validity = { type = "YEARS", value = "5" }

  parent_ca_arn            = module.root.arn
  parent_signing_algorithm = module.root.signing_algorithm
  path_length              = 0

  crl_custom_cname                  = "crl-issuing.${var.domain_name}"
  crl_bucket_additional_policy_json = module.issuing_crl_distribution.bucket_policy_json
  crl_bucket_access_log_enabled     = var.access_log_bucket != null
  crl_bucket_access_log_bucket      = var.access_log_bucket

  ocsp_enabled               = true
  ocsp_custom_cname          = "ocsp.${var.domain_name}"
  ocsp_create_route53_record = true
  ocsp_route53_zone_id       = var.issuing_account_route53_zone_id

  ram_share_enabled = true
  ram_principals    = { consumers = var.consumer_ou_arn }

  acm_renewal_permission_enabled = true
  issuer_template_names          = ["EndEntityServerAuthCertificate/V1", "EndEntityClientAuthCertificate/V1"]

  alarm_sns_topic_arn = aws_sns_topic.pki.arn
  event_types         = ["revocation", "crl_generation"]
  event_targets       = { pki_sns = { arn = aws_sns_topic.pki.arn } }

  audit_report_bucket_enabled  = true
  audit_report_expiration_days = 400

  tags = var.tags
}

module "issuing_crl_distribution" {
  source = "../../modules/crl-distribution"

  name                        = "${var.name_prefix}-issuing-crl"
  cname                       = "crl-issuing.${var.domain_name}"
  bucket_arn                  = module.issuing.crl_bucket_arn
  bucket_regional_domain_name = module.issuing.crl_bucket_regional_domain_name
  acm_certificate_arn         = var.issuing_cloudfront_certificate_arn
  create_route53_records      = true
  route53_zone_id             = var.issuing_account_route53_zone_id

  tags = var.tags
}

resource "aws_sns_topic" "pki" {
  name              = "${var.name_prefix}-pki-alerts"
  kms_master_key_id = "alias/aws/sns"

  tags = var.tags
}

data "aws_iam_policy_document" "pki_topic" {
  statement {
    sid       = "AllowCloudWatchAndEventBridge"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.pki.arn]

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com", "events.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.issuing_account_id]
    }
  }
}

resource "aws_sns_topic_policy" "pki" {
  arn    = aws_sns_topic.pki.arn
  policy = data.aws_iam_policy_document.pki_topic.json
}

# Consumers attach these to their own roles; the module creates no roles.
resource "aws_iam_policy" "issuer" {
  name   = "${var.name_prefix}-pki-issuer"
  policy = module.issuing.issuer_policy_json

  tags = var.tags
}

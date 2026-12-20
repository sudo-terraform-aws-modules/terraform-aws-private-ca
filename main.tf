data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
  region     = data.aws_region.current.region
  dns_suffix = data.aws_partition.current.dns_suffix

  signing_mode = coalesce(var.signing_mode, var.type == "ROOT" ? "self" : "parent")

  default_signing_algorithm = {
    RSA_2048      = "SHA256WITHRSA"
    RSA_3072      = "SHA256WITHRSA"
    RSA_4096      = "SHA256WITHRSA"
    EC_prime256v1 = "SHA256WITHECDSA"
    EC_secp384r1  = "SHA384WITHECDSA"
    EC_secp521r1  = "SHA512WITHECDSA"
    ML_DSA_44     = "ML_DSA_44"
    ML_DSA_65     = "ML_DSA_65"
    ML_DSA_87     = "ML_DSA_87"
  }
  signing_algorithm = coalesce(var.signing_algorithm, local.default_signing_algorithm[var.key_algorithm])

  key_family = (
    substr(var.key_algorithm, 0, 4) == "RSA_" ? "RSA" :
    substr(var.key_algorithm, 0, 3) == "EC_" ? "EC" : "ML_DSA"
  )
  signing_algorithm_matches_key = (
    local.key_family == "RSA" ? can(regex("^SHA(256|384|512)WITHRSA$", local.signing_algorithm)) :
    local.key_family == "EC" ? can(regex("^SHA(256|384|512)WITHECDSA$", local.signing_algorithm)) :
    local.signing_algorithm == var.key_algorithm
  )

  validity = coalesce(var.validity, var.type == "ROOT" ? { type = "YEARS", value = "10" } : { type = "YEARS", value = "5" })

  install_certificate = local.signing_mode != "external" || var.certificate != null

  template_arn_prefix = "arn:${local.partition}:acm-pca:::template"
  template_names = [
    "EndEntityCertificate/V1",
    "EndEntityClientAuthCertificate/V1",
    "EndEntityServerAuthCertificate/V1",
    "CodeSigningCertificate/V1",
    "OCSPSigningCertificate/V1",
    "BlankEndEntityCertificate_APICSRPassthrough/V1",
    "RootCACertificate/V1",
    "SubordinateCACertificate_PathLen0/V1",
    "SubordinateCACertificate_PathLen1/V1",
    "SubordinateCACertificate_PathLen2/V1",
    "SubordinateCACertificate_PathLen3/V1",
  ]
  template_arns = { for t in local.template_names : t => "${local.template_arn_prefix}/${t}" }

  # The CA ID is the last ARN segment and is the file name of the published CRL.
  ca_id = reverse(split("/", aws_acmpca_certificate_authority.this.arn))[0]

  tags = merge(var.tags, { "terraform-module" = "terraform-aws-private-ca" })
}

resource "aws_acmpca_certificate_authority" "this" {
  type                            = var.type
  usage_mode                      = var.usage_mode
  key_storage_security_standard   = var.key_storage_security_standard
  permanent_deletion_time_in_days = var.permanent_deletion_time_in_days
  enabled                         = var.enabled

  certificate_authority_configuration {
    key_algorithm     = var.key_algorithm
    signing_algorithm = local.signing_algorithm

    subject {
      common_name                  = var.subject.common_name
      organization                 = var.subject.organization
      organizational_unit          = var.subject.organizational_unit
      country                      = var.subject.country
      state                        = var.subject.state
      locality                     = var.subject.locality
      distinguished_name_qualifier = var.subject.distinguished_name_qualifier
      generation_qualifier         = var.subject.generation_qualifier
      given_name                   = var.subject.given_name
      initials                     = var.subject.initials
      pseudonym                    = var.subject.pseudonym
      surname                      = var.subject.surname
      title                        = var.subject.title
    }
  }

  revocation_configuration {
    crl_configuration {
      enabled            = var.crl_enabled
      expiration_in_days = var.crl_enabled ? var.crl_expiration_in_days : null
      custom_cname       = var.crl_enabled ? var.crl_custom_cname : null
      custom_path        = var.crl_enabled ? var.crl_custom_path : null
      s3_bucket_name     = var.crl_enabled ? local.crl_bucket_name : null
      s3_object_acl      = var.crl_enabled ? "BUCKET_OWNER_FULL_CONTROL" : null
    }

    ocsp_configuration {
      enabled           = var.ocsp_enabled
      ocsp_custom_cname = var.ocsp_enabled ? var.ocsp_custom_cname : null
    }
  }

  tags = local.tags

  # The service checks bucket access when CRL publishing is configured.
  depends_on = [aws_s3_bucket_policy.crl]

  lifecycle {
    precondition {
      condition     = local.signing_algorithm_matches_key
      error_message = "signing_algorithm does not match key_algorithm: RSA keys need SHA*WITHRSA, EC keys need SHA*WITHECDSA, ML-DSA keys need the same ML_DSA_* level."
    }

    precondition {
      condition     = !var.crl_enabled || var.crl_custom_cname != null
      error_message = "crl_custom_cname is required when crl_enabled is true; without it the S3 bucket hostname is written into every certificate permanently."
    }

    precondition {
      condition     = !var.crl_enabled || var.crl_create_bucket || var.crl_s3_bucket_name != null
      error_message = "crl_s3_bucket_name is required when crl_enabled is true and crl_create_bucket is false."
    }

    precondition {
      condition     = var.usage_mode != "SHORT_LIVED_CERTIFICATE" || (!var.crl_enabled && !var.ocsp_enabled)
      error_message = "SHORT_LIVED_CERTIFICATE mode does not use revocation: set crl_enabled and ocsp_enabled to false."
    }

    precondition {
      condition     = !(var.ram_share_enabled && var.resource_policy_enabled)
      error_message = "Use either ram_share_enabled or resource_policy on a CA, not both."
    }

    precondition {
      condition     = !var.ram_share_enabled || length(var.ram_principals) > 0
      error_message = "ram_principals must not be empty when ram_share_enabled is true."
    }

    precondition {
      condition     = !var.crl_bucket_access_log_enabled || var.crl_bucket_access_log_bucket != null
      error_message = "crl_bucket_access_log_bucket is required when crl_bucket_access_log_enabled is true."
    }

    precondition {
      condition     = var.ram_allow_subordinate_ca_permission || !anytrue([for a in local.ram_permission_arns : can(regex("(?i)subordinate", a))])
      error_message = "ram_permission_arns grants subordinate CA issuance; set ram_allow_subordinate_ca_permission = true only if consumers must build their own CA under this chain."
    }

    precondition {
      condition     = (local.signing_mode == "self") == (var.type == "ROOT")
      error_message = "signing_mode self is required for a ROOT CA and invalid for a SUBORDINATE CA."
    }

    precondition {
      condition     = local.signing_mode != "parent" || (var.parent_ca_arn != null && var.parent_signing_algorithm != null)
      error_message = "parent_ca_arn and parent_signing_algorithm are required in parent mode."
    }

    precondition {
      condition     = var.key_storage_security_standard != "CCPC_LEVEL_1_OR_HIGHER" || local.partition == "aws-cn"
      error_message = "CCPC_LEVEL_1_OR_HIGHER is only valid in the aws-cn partition."
    }
  }
}

resource "aws_acmpca_certificate_authority_certificate" "this" {
  count = local.install_certificate ? 1 : 0

  certificate_authority_arn = aws_acmpca_certificate_authority.this.arn

  certificate = (
    local.signing_mode == "self" ? aws_acmpca_certificate.self_signed[0].certificate :
    local.signing_mode == "parent" ? aws_acmpca_certificate.issued_by_parent[0].certificate :
    var.certificate
  )
  certificate_chain = (
    local.signing_mode == "self" ? null :
    local.signing_mode == "parent" ? aws_acmpca_certificate.issued_by_parent[0].certificate_chain :
    var.certificate_chain
  )

  lifecycle {
    create_before_destroy = true

    # Checked here, not on the CA, so a certificate derived from the CA's CSR is no cycle.
    precondition {
      condition     = (var.certificate == null) == (var.certificate_chain == null)
      error_message = "certificate and certificate_chain must be set together."
    }

    precondition {
      condition     = local.signing_mode == "external" || var.certificate == null
      error_message = "certificate and certificate_chain are only used in external mode."
    }
  }
}

# The resource does not refresh certificate, chain or validity dates after install in the
# same apply, and has no status attribute; read them back once the install has run.
data "aws_acmpca_certificate_authority" "this" {
  arn = aws_acmpca_certificate_authority.this.arn

  depends_on = [aws_acmpca_certificate_authority_certificate.this]
}

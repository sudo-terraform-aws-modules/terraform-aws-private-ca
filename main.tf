data "aws_partition" "current" {}

locals {
  partition = data.aws_partition.current.partition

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

  tags = local.tags

  lifecycle {
    precondition {
      condition     = local.signing_algorithm_matches_key
      error_message = "signing_algorithm does not match key_algorithm: RSA keys need SHA*WITHRSA, EC keys need SHA*WITHECDSA, ML-DSA keys need the same ML_DSA_* level."
    }

    precondition {
      condition     = var.key_storage_security_standard != "CCPC_LEVEL_1_OR_HIGHER" || local.partition == "aws-cn"
      error_message = "CCPC_LEVEL_1_OR_HIGHER is only valid in the aws-cn partition."
    }
  }
}

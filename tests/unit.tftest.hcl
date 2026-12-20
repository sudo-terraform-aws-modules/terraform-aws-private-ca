# Unit tests run against mock providers and need no AWS credentials. Cross-variable rules
# are lifecycle preconditions on the CA (variable validation cannot reference other
# variables below Terraform 1.9), so their failures are expected on the CA resource.

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition  = "aws"
      dns_suffix = "amazonaws.com"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-west-1"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_acmpca_certificate_authority" {
    defaults = {
      arn = "arn:aws:acm-pca:eu-west-1:111111111111:certificate-authority/11111111-2222-3333-4444-555555555555"
    }
  }
}

mock_provider "aws" {
  alias = "issuer"
}

variables {
  name          = "test-root-g1"
  type          = "ROOT"
  key_algorithm = "EC_secp384r1"
  subject = {
    common_name = "Test Root CA G1"
  }
  crl_custom_cname = "crl.example.com"
}

run "root_defaults_are_safe" {
  command = plan

  assert {
    condition     = aws_acmpca_certificate_authority.this.key_storage_security_standard == "FIPS_140_2_LEVEL_3_OR_HIGHER"
    error_message = "Key storage must default to FIPS 140-2 Level 3."
  }

  assert {
    condition     = aws_acmpca_certificate_authority.this.permanent_deletion_time_in_days == 30
    error_message = "Deletion window must default to 30 days."
  }

  assert {
    condition     = aws_acmpca_certificate_authority.this.certificate_authority_configuration[0].signing_algorithm == "SHA384WITHECDSA"
    error_message = "EC_secp384r1 must derive SHA384WITHECDSA."
  }

  assert {
    condition     = length(aws_acmpca_certificate.self_signed) == 1 && length(aws_acmpca_certificate.issued_by_parent) == 0
    error_message = "A ROOT CA must self-sign."
  }

  assert {
    condition     = aws_acmpca_certificate.self_signed[0].template_arn == "arn:aws:acm-pca:::template/RootCACertificate/V1"
    error_message = "Root must use the RootCACertificate/V1 template."
  }

  assert {
    condition     = aws_acmpca_certificate.self_signed[0].validity[0].type == "YEARS" && aws_acmpca_certificate.self_signed[0].validity[0].value == "10"
    error_message = "Root validity must default to 10 years."
  }

  assert {
    condition     = aws_acmpca_certificate_authority.this.revocation_configuration[0].crl_configuration[0].s3_object_acl == "BUCKET_OWNER_FULL_CONTROL"
    error_message = "CRL objects must use BUCKET_OWNER_FULL_CONTROL."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.crl[0].block_public_acls,
      aws_s3_bucket_public_access_block.crl[0].block_public_policy,
      aws_s3_bucket_public_access_block.crl[0].ignore_public_acls,
      aws_s3_bucket_public_access_block.crl[0].restrict_public_buckets,
    ])
    error_message = "The CRL bucket must block all public access."
  }

  assert {
    condition     = aws_s3_bucket.crl[0].bucket == "test-root-g1-crl-111111111111"
    error_message = "CRL bucket name must derive from name and account."
  }

  assert {
    condition     = aws_s3_bucket_versioning.crl[0].versioning_configuration[0].status == "Enabled"
    error_message = "CRL bucket versioning must be on."
  }

  assert {
    condition     = length(aws_ram_resource_share.this) == 0 && length(aws_acmpca_policy.this) == 0 && length(aws_acmpca_permission.acm) == 0
    error_message = "No sharing or service permission by default."
  }

  assert {
    condition     = output.template_arns["SubordinateCACertificate_PathLen0/V1"] == "arn:aws:acm-pca:::template/SubordinateCACertificate_PathLen0/V1"
    error_message = "Template ARNs must be built from the partition."
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.misconfigured_crl_bucket) == 1 && aws_cloudwatch_metric_alarm.crl_not_generated[0].evaluation_periods == 6
    error_message = "CRL alarms must exist and alarm one day before a 7-day CRL expires."
  }
}

# The CA ARN is only known after apply; mocked apply needs no credentials.
run "crl_url_uses_cname_and_ca_id" {
  command = apply

  assert {
    condition     = output.crl_url == "http://crl.example.com/crl/11111111-2222-3333-4444-555555555555.crl"
    error_message = "CRL URL must use the custom CNAME and CA ID."
  }

  assert {
    condition     = output.id == "11111111-2222-3333-4444-555555555555"
    error_message = "id must be the last ARN segment."
  }
}

run "subordinate_parent_mode" {
  command = plan

  variables {
    name                     = "test-issuing-g1"
    type                     = "SUBORDINATE"
    key_algorithm            = "RSA_2048"
    parent_ca_arn            = "arn:aws:acm-pca:eu-west-1:222222222222:certificate-authority/aaaa"
    parent_signing_algorithm = "SHA384WITHECDSA"
    path_length              = 1
  }

  assert {
    condition     = aws_acmpca_certificate.issued_by_parent[0].template_arn == "arn:aws:acm-pca:::template/SubordinateCACertificate_PathLen1/V1"
    error_message = "path_length must select the matching subordinate template."
  }

  assert {
    condition     = aws_acmpca_certificate.issued_by_parent[0].signing_algorithm == "SHA384WITHECDSA"
    error_message = "The parent's signing algorithm must be used to sign the subordinate."
  }

  assert {
    condition     = aws_acmpca_certificate_authority.this.certificate_authority_configuration[0].signing_algorithm == "SHA256WITHRSA"
    error_message = "RSA keys must derive SHA256WITHRSA."
  }

  assert {
    condition     = aws_acmpca_certificate.issued_by_parent[0].validity[0].value == "5"
    error_message = "Subordinate validity must default to 5 years."
  }
}

run "external_mode_phase_one_does_not_install" {
  command = plan

  variables {
    type          = "SUBORDINATE"
    signing_mode  = "external"
    key_algorithm = "RSA_3072"
  }

  assert {
    condition     = length(aws_acmpca_certificate_authority_certificate.this) == 0
    error_message = "External mode must not install until certificate is supplied."
  }
}

run "external_mode_phase_two_installs" {
  command = plan

  variables {
    type              = "SUBORDINATE"
    signing_mode      = "external"
    key_algorithm     = "RSA_3072"
    certificate       = "-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----"
    certificate_chain = "-----BEGIN CERTIFICATE-----\nMIIC\n-----END CERTIFICATE-----"
  }

  assert {
    condition     = length(aws_acmpca_certificate_authority_certificate.this) == 1
    error_message = "External mode must install once certificate is supplied."
  }
}

run "ram_share_defaults_to_end_entity_permission" {
  command = plan

  variables {
    ram_share_enabled = true
    ram_principals    = { workloads = "arn:aws:organizations::111111111111:ou/o-abcdefghij/ou-ab12-cdefghij" }
  }

  assert {
    condition     = aws_ram_resource_share.this[0].allow_external_principals == false
    error_message = "RAM share must not allow external principals."
  }

  assert {
    condition     = one(aws_ram_resource_share.this[0].permission_arns) == "arn:aws:ram::aws:permission/AWSRAMBlankEndEntityCertificateAPICSRPassthroughIssuanceCertificateAuthority"
    error_message = "RAM must default to the end-entity-only permission."
  }
}

run "short_lived_without_revocation_is_valid" {
  command = plan

  variables {
    usage_mode  = "SHORT_LIVED_CERTIFICATE"
    crl_enabled = false
  }

  assert {
    condition     = length(aws_s3_bucket.crl) == 0 && length(aws_cloudwatch_metric_alarm.crl_not_generated) == 0
    error_message = "No CRL bucket or CRL alarms without CRL."
  }
}

# Validation failures

run "rejects_rsa_key_with_ecdsa_signing" {
  command = plan

  variables {
    key_algorithm     = "RSA_4096"
    signing_algorithm = "SHA256WITHECDSA"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_ec_key_with_rsa_signing" {
  command = plan

  variables {
    key_algorithm     = "EC_prime256v1"
    signing_algorithm = "SHA256WITHRSA"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_ml_dsa_level_mismatch" {
  command = plan

  variables {
    key_algorithm     = "ML_DSA_65"
    signing_algorithm = "ML_DSA_87"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_unknown_key_algorithm" {
  command = plan

  variables {
    key_algorithm = "SM2"
  }

  expect_failures = [var.key_algorithm]
}

run "rejects_crl_without_cname" {
  command = plan

  variables {
    crl_custom_cname = null
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_ram_and_resource_policy_together" {
  command = plan

  variables {
    ram_share_enabled       = true
    ram_principals          = { a = "222222222222" }
    resource_policy_enabled = true
    resource_policy         = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_subordinate_ram_permission_without_opt_in" {
  command = plan

  variables {
    ram_share_enabled   = true
    ram_principals      = { a = "222222222222" }
    ram_permission_arns = ["arn:aws:ram::aws:permission/AWSRAMSubordinateCACertificatePathLen0IssuanceCertificateAuthority"]
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_short_lived_with_crl" {
  command = plan

  variables {
    usage_mode = "SHORT_LIVED_CERTIFICATE"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_short_lived_with_ocsp" {
  command = plan

  variables {
    usage_mode   = "SHORT_LIVED_CERTIFICATE"
    crl_enabled  = false
    ocsp_enabled = true
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_self_signing_for_subordinate" {
  command = plan

  variables {
    type         = "SUBORDINATE"
    signing_mode = "self"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_parent_mode_without_parent" {
  command = plan

  variables {
    type = "SUBORDINATE"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_certificate_without_chain" {
  command = plan

  variables {
    type         = "SUBORDINATE"
    signing_mode = "external"
    certificate  = "-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----"
  }

  expect_failures = [aws_acmpca_certificate_authority_certificate.this]
}

run "rejects_ccpc_outside_china" {
  command = plan

  variables {
    key_storage_security_standard = "CCPC_LEVEL_1_OR_HIGHER"
  }

  expect_failures = [aws_acmpca_certificate_authority.this]
}

run "rejects_deletion_window_out_of_range" {
  command = plan

  variables {
    permanent_deletion_time_in_days = 6
  }

  expect_failures = [var.permanent_deletion_time_in_days]
}

run "rejects_multiple_ram_permissions" {
  command = plan

  variables {
    ram_permission_arns = ["a", "b"]
  }

  expect_failures = [var.ram_permission_arns]
}

run "rejects_bad_ram_principal" {
  command = plan

  variables {
    ram_principals = { bad = "not-a-principal" }
  }

  expect_failures = [var.ram_principals]
}

run "rejects_resource_policy_flag_without_policy" {
  command = plan

  variables {
    resource_policy_enabled = true
  }

  expect_failures = [aws_acmpca_policy.this]
}

run "rejects_ocsp_record_without_zone" {
  command = plan

  variables {
    ocsp_enabled               = true
    ocsp_custom_cname          = "ocsp.example.com"
    ocsp_create_route53_record = true
  }

  expect_failures = [aws_route53_record.ocsp]
}

run "rejects_certificate_outside_external_mode" {
  command = plan

  variables {
    certificate       = "-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----"
    certificate_chain = "-----BEGIN CERTIFICATE-----\nMIIC\n-----END CERTIFICATE-----"
  }

  expect_failures = [aws_acmpca_certificate_authority_certificate.this]
}

run "rejects_audit_logging_without_target" {
  command = plan

  variables {
    audit_report_bucket_enabled            = true
    audit_report_bucket_access_log_enabled = true
  }

  expect_failures = [aws_s3_bucket_logging.audit]
}

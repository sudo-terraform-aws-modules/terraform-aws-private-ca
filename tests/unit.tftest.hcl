# Unit tests run against mock providers and need no AWS credentials.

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
    condition     = aws_acmpca_certificate_authority.this.certificate_authority_configuration[0].signing_algorithm == "SHA384WITHECDSA"
    error_message = "EC_secp384r1 must derive SHA384WITHECDSA."
  }
}

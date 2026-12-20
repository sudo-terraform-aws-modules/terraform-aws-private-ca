<!-- prettier-ignore-start -->
# terraform-aws-\<name\>

> Template README. Replace `<name>` and the `...` placeholders, fill in each section, then delete this note.

| [![Terraform CI](https://github.com/sudo-terraform-aws-modules/terraform-aws-<name>/actions/workflows/main.yml/badge.svg)](https://github.com/sudo-terraform-aws-modules/terraform-aws-<name>/actions/workflows/main.yml) | [![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.3.0-7B42BC?logo=terraform)](versions.tf) | [![AWS provider](https://img.shields.io/badge/aws%20provider-%3E%3D6.0.0-FF9900)](versions.tf) | [![License](https://img.shields.io/github/license/sudo-terraform-aws-modules/terraform-aws-<name>)](LICENSE) |
| --- | --- | --- | --- |

<img width="600" alt="SUDO x AWS" src="https://github.com/user-attachments/assets/f7044ff9-afce-4811-91c6-2f3c95635abb" />

Terraform module that creates ...

The defaults ...

## Usage

```hcl
module "<name>" {
  source  = "sudo-terraform-aws-modules/<name>/aws"
  version = "1.0.0"

  ...
}
```

See [examples/minimal](examples/minimal) and [examples/complete](examples/complete).

## Things to know before you apply

**Settings fixed at creation.** ...

<!-- prettier-ignore-end -->

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.0.0 |
| <a name="provider_aws.issuer"></a> [aws.issuer](#provider\_aws.issuer) | >= 6.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_acmpca_certificate.issued_by_parent](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_certificate) | resource |
| [aws_acmpca_certificate.self_signed](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_certificate) | resource |
| [aws_acmpca_certificate_authority.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_certificate_authority) | resource |
| [aws_acmpca_certificate_authority_certificate.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_certificate_authority_certificate) | resource |
| [aws_acmpca_certificate_authority.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/acmpca_certificate_authority) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_certificate"></a> [certificate](#input\_certificate) | PEM CA certificate signed by an external CA. Leave null on the first apply in external mode, then set it with certificate\_chain to install. Must be known at plan (a literal, file or variable), because it decides whether the install resource exists. | `string` | `null` | no |
| <a name="input_certificate_chain"></a> [certificate\_chain](#input\_certificate\_chain) | PEM chain of the external issuer, up to its root, that goes with certificate. | `string` | `null` | no |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | Whether the CA is enabled. Disable an offline-style root after it has signed its subordinates; re-enable it for each subordinate renewal. Create the CA enabled and disable it in a later apply. | `bool` | `true` | no |
| <a name="input_key_algorithm"></a> [key\_algorithm](#input\_key\_algorithm) | Key algorithm of the CA private key. ML\_DSA\_* needs a provider version that accepts it (verified on 6.75.0). Changing it replaces the CA. | `string` | n/a | yes |
| <a name="input_key_storage_security_standard"></a> [key\_storage\_security\_standard](#input\_key\_storage\_security\_standard) | HSM standard for the CA key. CCPC\_LEVEL\_1\_OR\_HIGHER is accepted only in the aws-cn partition, where FIPS 140-2 Level 3 is not offered. | `string` | `"FIPS_140_2_LEVEL_3_OR_HIGHER"` | no |
| <a name="input_parent_ca_arn"></a> [parent\_ca\_arn](#input\_parent\_ca\_arn) | ARN of the parent CA that signs this CA in parent mode. Reached through the aws.issuer provider. | `string` | `null` | no |
| <a name="input_parent_signing_algorithm"></a> [parent\_signing\_algorithm](#input\_parent\_signing\_algorithm) | Signing algorithm of the parent CA in parent mode (the parent's own signing\_algorithm output). Required because the data source does not expose it. | `string` | `null` | no |
| <a name="input_path_length"></a> [path\_length](#input\_path\_length) | Path length constraint on a subordinate certificate signed in parent mode. 0 means this CA can issue only end-entity certificates. | `number` | `0` | no |
| <a name="input_permanent_deletion_time_in_days"></a> [permanent\_deletion\_time\_in\_days](#input\_permanent\_deletion\_time\_in\_days) | Days the CA stays in PENDING\_DELETION, and can be restored, after destroy. | `number` | `30` | no |
| <a name="input_signing_algorithm"></a> [signing\_algorithm](#input\_signing\_algorithm) | Algorithm the CA signs with. Must match the key family: SHA*WITHRSA for RSA, SHA*WITHECDSA for EC, the same ML\_DSA\_* level for ML-DSA. Null derives it from key\_algorithm. Changing it replaces the CA. | `string` | `null` | no |
| <a name="input_signing_mode"></a> [signing\_mode](#input\_signing\_mode) | How the CA certificate is obtained. self: ROOT signs its own certificate. parent: a parent CA reachable through the aws.issuer provider signs it. external: the CSR is exported and an offline CA signs it; pass the result in certificate and certificate\_chain. Null means self for ROOT and parent for SUBORDINATE. | `string` | `null` | no |
| <a name="input_subject"></a> [subject](#input\_subject) | X.500 subject of the CA certificate. common\_name is required. Changing any field replaces the CA. | <pre>object({<br/>    common_name                  = string<br/>    organization                 = optional(string)<br/>    organizational_unit          = optional(string)<br/>    country                      = optional(string)<br/>    state                        = optional(string)<br/>    locality                     = optional(string)<br/>    distinguished_name_qualifier = optional(string)<br/>    generation_qualifier         = optional(string)<br/>    given_name                   = optional(string)<br/>    initials                     = optional(string)<br/>    pseudonym                    = optional(string)<br/>    surname                      = optional(string)<br/>    title                        = optional(string)<br/>  })</pre> | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource the module creates. | `map(string)` | `{}` | no |
| <a name="input_type"></a> [type](#input\_type) | CA type: ROOT or SUBORDINATE. Changing it replaces the CA. | `string` | n/a | yes |
| <a name="input_usage_mode"></a> [usage\_mode](#input\_usage\_mode) | GENERAL\_PURPOSE or SHORT\_LIVED\_CERTIFICATE. Short-lived caps certificate validity at 7 days and must run with CRL and OCSP off. Fixed at creation: the provider (6.75.0) neither replaces the CA nor applies a change, it shows a permanent in-place diff. | `string` | `"GENERAL_PURPOSE"` | no |
| <a name="input_validity"></a> [validity](#input\_validity) | Validity of the CA certificate. Changing it issues and installs a new certificate with the same key (renewal); see the README before doing so for a subordinate. Null means 10 YEARS for ROOT and 5 YEARS for SUBORDINATE. | <pre>object({<br/>    type  = string<br/>    value = string<br/>  })</pre> | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arn"></a> [arn](#output\_arn) | ARN of the certificate authority. |
| <a name="output_certificate"></a> [certificate](#output\_certificate) | PEM CA certificate, or null before install. |
| <a name="output_certificate_chain"></a> [certificate\_chain](#output\_certificate\_chain) | PEM chain above this CA, or null for a root or before install. |
| <a name="output_csr"></a> [csr](#output\_csr) | PEM certificate signing request of the CA. Hand this to the external signer in external mode. |
| <a name="output_id"></a> [id](#output\_id) | ID of the certificate authority (the last segment of the ARN, also the CRL file name). |
| <a name="output_not_after"></a> [not\_after](#output\_not\_after) | End of validity of the installed CA certificate. Nothing alarms on this natively; monitor it (see README). |
| <a name="output_not_before"></a> [not\_before](#output\_not\_before) | Start of validity of the installed CA certificate. |
| <a name="output_signing_algorithm"></a> [signing\_algorithm](#output\_signing\_algorithm) | Signing algorithm of this CA. Pass it as parent\_signing\_algorithm to the module call of each child CA. |
| <a name="output_signing_mode"></a> [signing\_mode](#output\_signing\_mode) | Resolved signing mode: self, parent or external. |
| <a name="output_status"></a> [status](#output\_status) | CA status read after any install in this apply: PENDING\_CERTIFICATE until a certificate is installed, then ACTIVE or DISABLED. |
| <a name="output_type"></a> [type](#output\_type) | CA type, ROOT or SUBORDINATE. |
<!-- END_TF_DOCS -->

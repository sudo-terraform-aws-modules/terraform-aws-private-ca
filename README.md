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

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_acmpca_certificate_authority.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_certificate_authority) | resource |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | Whether the CA is enabled. Disable an offline-style root after it has signed its subordinates; re-enable it for each subordinate renewal. Create the CA enabled and disable it in a later apply. | `bool` | `true` | no |
| <a name="input_key_algorithm"></a> [key\_algorithm](#input\_key\_algorithm) | Key algorithm of the CA private key. ML\_DSA\_* needs a provider version that accepts it (verified on 6.75.0). Changing it replaces the CA. | `string` | n/a | yes |
| <a name="input_key_storage_security_standard"></a> [key\_storage\_security\_standard](#input\_key\_storage\_security\_standard) | HSM standard for the CA key. CCPC\_LEVEL\_1\_OR\_HIGHER is accepted only in the aws-cn partition, where FIPS 140-2 Level 3 is not offered. | `string` | `"FIPS_140_2_LEVEL_3_OR_HIGHER"` | no |
| <a name="input_permanent_deletion_time_in_days"></a> [permanent\_deletion\_time\_in\_days](#input\_permanent\_deletion\_time\_in\_days) | Days the CA stays in PENDING\_DELETION, and can be restored, after destroy. | `number` | `30` | no |
| <a name="input_signing_algorithm"></a> [signing\_algorithm](#input\_signing\_algorithm) | Algorithm the CA signs with. Must match the key family: SHA*WITHRSA for RSA, SHA*WITHECDSA for EC, the same ML\_DSA\_* level for ML-DSA. Null derives it from key\_algorithm. Changing it replaces the CA. | `string` | `null` | no |
| <a name="input_subject"></a> [subject](#input\_subject) | X.500 subject of the CA certificate. common\_name is required. Changing any field replaces the CA. | <pre>object({<br/>    common_name                  = string<br/>    organization                 = optional(string)<br/>    organizational_unit          = optional(string)<br/>    country                      = optional(string)<br/>    state                        = optional(string)<br/>    locality                     = optional(string)<br/>    distinguished_name_qualifier = optional(string)<br/>    generation_qualifier         = optional(string)<br/>    given_name                   = optional(string)<br/>    initials                     = optional(string)<br/>    pseudonym                    = optional(string)<br/>    surname                      = optional(string)<br/>    title                        = optional(string)<br/>  })</pre> | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource the module creates. | `map(string)` | `{}` | no |
| <a name="input_type"></a> [type](#input\_type) | CA type: ROOT or SUBORDINATE. Changing it replaces the CA. | `string` | n/a | yes |
| <a name="input_usage_mode"></a> [usage\_mode](#input\_usage\_mode) | GENERAL\_PURPOSE or SHORT\_LIVED\_CERTIFICATE. Short-lived caps certificate validity at 7 days and must run with CRL and OCSP off. Fixed at creation: the provider (6.75.0) neither replaces the CA nor applies a change, it shows a permanent in-place diff. | `string` | `"GENERAL_PURPOSE"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arn"></a> [arn](#output\_arn) | ARN of the certificate authority. |
| <a name="output_csr"></a> [csr](#output\_csr) | PEM certificate signing request of the CA. Hand this to the external signer in external mode. |
| <a name="output_id"></a> [id](#output\_id) | ID of the certificate authority (the last segment of the ARN, also the CRL file name). |
| <a name="output_signing_algorithm"></a> [signing\_algorithm](#output\_signing\_algorithm) | Signing algorithm of this CA. Pass it as parent\_signing\_algorithm to the module call of each child CA. |
| <a name="output_type"></a> [type](#output\_type) | CA type, ROOT or SUBORDINATE. |
<!-- END_TF_DOCS -->

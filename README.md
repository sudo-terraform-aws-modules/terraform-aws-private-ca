<!-- prettier-ignore-start -->
# terraform-aws-private-ca

| [![Terraform CI](https://github.com/sudo-terraform-aws-modules/terraform-aws-private-ca/actions/workflows/main.yml/badge.svg)](https://github.com/sudo-terraform-aws-modules/terraform-aws-private-ca/actions/workflows/main.yml) | [![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.3.0-7B42BC?logo=terraform)](versions.tf) | [![AWS provider](https://img.shields.io/badge/aws%20provider-%3E%3D6.0.0-FF9900)](versions.tf) | [![License](https://img.shields.io/github/license/sudo-terraform-aws-modules/terraform-aws-private-ca)](LICENSE) |
| --- | --- | --- | --- |

<img width="600" alt="SUDO x AWS" src="https://github.com/user-attachments/assets/f7044ff9-afce-4811-91c6-2f3c95635abb" />

Terraform module that creates one AWS Private CA certificate authority and installs its CA certificate, with optional CRL publishing, OCSP, RAM or resource-policy sharing, ACM renewal permission, CloudWatch alarms, EventBridge rules, an audit report bucket and least-privilege IAM policy outputs. Compose a hierarchy by calling it once per CA.

## Usage

```hcl
module "root" {
  source = "sudo-terraform-aws-modules/private-ca/aws"

  providers = { aws.issuer = aws }

  name             = "acme-root-g1"
  type             = "ROOT"
  key_algorithm    = "EC_secp384r1"
  subject          = { common_name = "Acme Root CA G1", organization = "Acme", country = "SA" }
  crl_custom_cname = "crl.pki.acme.example"
}

module "issuing" {
  source = "sudo-terraform-aws-modules/private-ca/aws"

  providers = { aws.issuer = aws } # provider for the parent's account

  name                     = "acme-issuing-g1"
  type                     = "SUBORDINATE"
  key_algorithm            = "EC_prime256v1"
  subject                  = { common_name = "Acme Issuing CA G1", organization = "Acme", country = "SA" }
  parent_ca_arn            = module.root.arn
  parent_signing_algorithm = module.root.signing_algorithm
  crl_custom_cname         = "crl.pki.acme.example"
}
```

`aws.issuer` is required on every call; pass the default provider when there is no parent or it is in the same account. `signing_mode` defaults to `self` for a ROOT and `parent` for a SUBORDINATE; use `external` for an offline root (apply once, sign the `csr` output, apply again with `certificate` and `certificate_chain`).

Examples: [minimal](examples/minimal) (root and issuing CA, CRL behind CloudFront), [complete](examples/complete) (cross-account, RAM share, OCSP, alarms), [external-signing](examples/external-signing). Serve CRLs with [modules/crl-distribution](modules/crl-distribution) or your own web server.

## Before you apply

- **Replacement creates a new trust anchor.** Changing `key_algorithm`, `signing_algorithm`, `subject`, `type` or `key_storage_security_standard` replaces the CA and orphans every certificate it issued. `usage_mode` is also fixed at creation, but the provider shows a change as a permanent in-place diff instead. Callers cannot add `prevent_destroy` to a module resource, so fail CI on a planned CA delete and deny `acm-pca:DeleteCertificateAuthority` by SCP. Use a generation suffix (`-g1`, `-g2`) so rotation is a new module call.
- **Subordinate renewal revokes the old certificate unless you remove it from state first.** Run `terraform state rm 'module.<name>.aws_acmpca_certificate.issued_by_parent[0]'`, then change `validity` and confirm the plan does not replace `aws_acmpca_certificate_authority.this`. The parent must be enabled to sign.
- **Deletion is delayed.** Destroy leaves the CA in `PENDING_DELETION` for `permanent_deletion_time_in_days` (7 to 30), restorable in that window. Destroy subordinates before parents.
- **The private key never enters state.** It stays in the AWS Private CA HSM; state holds only the CSR and certificates.
- **Cost.** A general-purpose CA is $400 a month and a short-lived CA $50 a month, charged while disabled and until deleted. Short-lived mode requires CRL and OCSP off and caps certificates at 7 days.
- **CRL needs a hostname.** `crl_custom_cname` is required with CRL on, so the S3 hostname never lands in certificates. OCSP is AWS-hosted and public; private networks still need the CRL.
- **RAM permission is the security control.** The default allows end-entity issuance only; a subordinate-CA permission requires `ram_allow_subordinate_ca_permission = true`. RAM and `resource_policy` are mutually exclusive.
- **No expiry alarm exists.** Monitor the `not_after` output.

## Limitations

- `crl_type` (partitioned CRLs) and the CDP `omit_extension` setting are not in the AWS provider yet (checked on 6.75.0).
- Not yet proven against real AWS: RAM with a resource policy on one CA, ACM renewal through a shared CA from another account, and SSE-KMS on the CRL bucket.
- Out of scope: leaf certificate issuance (use ACM or the API; `tls_private_key` would put keys in state), SCEP and AD connectors, organization-level RAM enablement, and the us-east-1 CloudFront certificate.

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
| [aws_acmpca_permission.acm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_permission) | resource |
| [aws_acmpca_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acmpca_policy) | resource |
| [aws_cloudwatch_event_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_cloudwatch_metric_alarm.crl_not_generated](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.misconfigured_crl_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_ram_principal_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ram_principal_association) | resource |
| [aws_ram_resource_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ram_resource_association) | resource |
| [aws_ram_resource_share.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ram_resource_share) | resource |
| [aws_route53_record.ocsp](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_s3_bucket.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_lifecycle_configuration.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_lifecycle_configuration.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_logging.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_logging) | resource |
| [aws_s3_bucket_logging.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_logging) | resource |
| [aws_s3_bucket_ownership_controls.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_ownership_controls.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_policy.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_policy.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_public_access_block.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_public_access_block.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.audit](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_s3_bucket_versioning.crl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_acmpca_certificate_authority.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/acmpca_certificate_authority) | data source |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.audit_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.crl_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.issuer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.read_only](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.revoker](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_acm_renewal_permission_enabled"></a> [acm\_renewal\_permission\_enabled](#input\_acm\_renewal\_permission\_enabled) | Grant acm.amazonaws.com IssueCertificate, GetCertificate and ListPermissions in this account so ACM can renew private certificates it issued from this CA. | `bool` | `false` | no |
| <a name="input_alarm_sns_topic_arn"></a> [alarm\_sns\_topic\_arn](#input\_alarm\_sns\_topic\_arn) | SNS topic for alarm and OK notifications. Null creates alarms without actions. | `string` | `null` | no |
| <a name="input_alarms_enabled"></a> [alarms\_enabled](#input\_alarms\_enabled) | Create CloudWatch alarms on MisconfiguredCRLBucket and missing CRLGenerated. Only applies when crl\_enabled is true. | `bool` | `true` | no |
| <a name="input_audit_report_bucket_access_log_bucket"></a> [audit\_report\_bucket\_access\_log\_bucket](#input\_audit\_report\_bucket\_access\_log\_bucket) | Existing bucket that receives S3 server access logs for the audit report bucket when audit\_report\_bucket\_access\_log\_enabled is true. | `string` | `null` | no |
| <a name="input_audit_report_bucket_access_log_enabled"></a> [audit\_report\_bucket\_access\_log\_enabled](#input\_audit\_report\_bucket\_access\_log\_enabled) | Send S3 server access logs for the audit report bucket to audit\_report\_bucket\_access\_log\_bucket. | `bool` | `false` | no |
| <a name="input_audit_report_bucket_enabled"></a> [audit\_report\_bucket\_enabled](#input\_audit\_report\_bucket\_enabled) | Create a bucket and policy that CreateCertificateAuthorityAuditReport can write to. Report generation is scheduled outside the module. | `bool` | `false` | no |
| <a name="input_audit_report_bucket_name"></a> [audit\_report\_bucket\_name](#input\_audit\_report\_bucket\_name) | Audit report bucket name. Null derives <name>-audit-<account\_id>. | `string` | `null` | no |
| <a name="input_audit_report_expiration_days"></a> [audit\_report\_expiration\_days](#input\_audit\_report\_expiration\_days) | Days to keep audit reports. Null keeps them indefinitely. | `number` | `null` | no |
| <a name="input_certificate"></a> [certificate](#input\_certificate) | PEM CA certificate signed by an external CA. Leave null on the first apply in external mode, then set it with certificate\_chain to install. Must be known at plan (a literal, file or variable), because it decides whether the install resource exists. | `string` | `null` | no |
| <a name="input_certificate_chain"></a> [certificate\_chain](#input\_certificate\_chain) | PEM chain of the external issuer, up to its root, that goes with certificate. | `string` | `null` | no |
| <a name="input_crl_bucket_access_log_bucket"></a> [crl\_bucket\_access\_log\_bucket](#input\_crl\_bucket\_access\_log\_bucket) | Existing bucket that receives S3 server access logs for the CRL bucket when crl\_bucket\_access\_log\_enabled is true. | `string` | `null` | no |
| <a name="input_crl_bucket_access_log_enabled"></a> [crl\_bucket\_access\_log\_enabled](#input\_crl\_bucket\_access\_log\_enabled) | Send S3 server access logs for the created CRL bucket to crl\_bucket\_access\_log\_bucket. A separate flag so the bucket name may be unknown until apply. | `bool` | `false` | no |
| <a name="input_crl_bucket_additional_policy_json"></a> [crl\_bucket\_additional\_policy\_json](#input\_crl\_bucket\_additional\_policy\_json) | Extra bucket policy JSON merged into the created CRL bucket policy, for example the bucket\_policy\_json output of modules/crl-distribution. | `string` | `null` | no |
| <a name="input_crl_bucket_force_destroy"></a> [crl\_bucket\_force\_destroy](#input\_crl\_bucket\_force\_destroy) | Allow destroy to delete a CRL bucket that still holds objects. Keep false outside sandboxes. | `bool` | `false` | no |
| <a name="input_crl_bucket_noncurrent_version_expiration_days"></a> [crl\_bucket\_noncurrent\_version\_expiration\_days](#input\_crl\_bucket\_noncurrent\_version\_expiration\_days) | Days to keep superseded CRL object versions. | `number` | `90` | no |
| <a name="input_crl_create_bucket"></a> [crl\_create\_bucket](#input\_crl\_create\_bucket) | Create the CRL bucket. Set false and pass crl\_s3\_bucket\_name to use an existing bucket, which must be in the CA Region (not checked at plan); apply crl\_bucket\_policy\_json to it yourself unless another module call manages it. | `bool` | `true` | no |
| <a name="input_crl_custom_cname"></a> [crl\_custom\_cname](#input\_crl\_custom\_cname) | Hostname written into the CRL distribution point of every certificate, for example crl.pki.example.com. Without a scheme or path. | `string` | `null` | no |
| <a name="input_crl_custom_path"></a> [crl\_custom\_path](#input\_crl\_custom\_path) | Object prefix for the CRL in the bucket and in the distribution point URL. Null uses the service default (crl). | `string` | `null` | no |
| <a name="input_crl_enabled"></a> [crl\_enabled](#input\_crl\_enabled) | Publish a CRL to S3. Requires crl\_custom\_cname so the S3 hostname never lands in issued certificates. | `bool` | `true` | no |
| <a name="input_crl_expiration_in_days"></a> [crl\_expiration\_in\_days](#input\_crl\_expiration\_in\_days) | Validity of each CRL. AWS Private CA regenerates it before expiry. | `number` | `7` | no |
| <a name="input_crl_generated_alarm_days"></a> [crl\_generated\_alarm\_days](#input\_crl\_generated\_alarm\_days) | Days without a CRLGenerated datapoint before alarming. Null derives crl\_expiration\_in\_days - 1, capped to 1..7. | `number` | `null` | no |
| <a name="input_crl_s3_bucket_name"></a> [crl\_s3\_bucket\_name](#input\_crl\_s3\_bucket\_name) | CRL bucket name. Null with crl\_create\_bucket derives <name>-crl-<account\_id>. | `string` | `null` | no |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | Whether the CA is enabled. Disable an offline-style root after it has signed its subordinates; re-enable it for each subordinate renewal. Create the CA enabled and disable it in a later apply. | `bool` | `true` | no |
| <a name="input_event_targets"></a> [event\_targets](#input\_event\_targets) | EventBridge targets attached to every rule in event\_types, keyed by a stable name. Null creates no rules. | <pre>map(object({<br/>    arn      = string<br/>    role_arn = optional(string)<br/>  }))</pre> | `null` | no |
| <a name="input_event_types"></a> [event\_types](#input\_event\_types) | AWS Private CA events to route through EventBridge: issuance, revocation, crl\_generation. | `list(string)` | <pre>[<br/>  "revocation",<br/>  "crl_generation"<br/>]</pre> | no |
| <a name="input_issuer_template_names"></a> [issuer\_template\_names](#input\_issuer\_template\_names) | Template names (for example EndEntityServerAuthCertificate/V1) the issuer policy output allows through the acm-pca:TemplateArn condition. | `list(string)` | <pre>[<br/>  "EndEntityCertificate/V1"<br/>]</pre> | no |
| <a name="input_key_algorithm"></a> [key\_algorithm](#input\_key\_algorithm) | Key algorithm of the CA private key. ML\_DSA\_* needs a provider version that accepts it (verified on 6.75.0). Changing it replaces the CA. | `string` | n/a | yes |
| <a name="input_key_storage_security_standard"></a> [key\_storage\_security\_standard](#input\_key\_storage\_security\_standard) | HSM standard for the CA key. CCPC\_LEVEL\_1\_OR\_HIGHER is accepted only in the aws-cn partition, where FIPS 140-2 Level 3 is not offered. | `string` | `"FIPS_140_2_LEVEL_3_OR_HIGHER"` | no |
| <a name="input_name"></a> [name](#input\_name) | Short lowercase name for this CA, used for the RAM share, alarms, EventBridge rules and default bucket names. Include a generation suffix (for example acme-issuing-g1) so a rotation is a new CA, not a replacement. | `string` | n/a | yes |
| <a name="input_ocsp_create_route53_record"></a> [ocsp\_create\_route53\_record](#input\_ocsp\_create\_route53\_record) | Create ocsp\_custom\_cname in ocsp\_route53\_zone\_id as a CNAME to the AWS responder. A separate flag so the zone ID may be unknown until apply. | `bool` | `false` | no |
| <a name="input_ocsp_custom_cname"></a> [ocsp\_custom\_cname](#input\_ocsp\_custom\_cname) | Hostname written into the AIA OCSP field instead of the AWS responder hostname. | `string` | `null` | no |
| <a name="input_ocsp_enabled"></a> [ocsp\_enabled](#input\_ocsp\_enabled) | Enable the AWS-managed OCSP responder. It is public; clients without an internet path cannot reach it. | `bool` | `false` | no |
| <a name="input_ocsp_route53_zone_id"></a> [ocsp\_route53\_zone\_id](#input\_ocsp\_route53\_zone\_id) | Route 53 zone for the OCSP CNAME when ocsp\_create\_route53\_record is true. | `string` | `null` | no |
| <a name="input_parent_ca_arn"></a> [parent\_ca\_arn](#input\_parent\_ca\_arn) | ARN of the parent CA that signs this CA in parent mode. Reached through the aws.issuer provider. | `string` | `null` | no |
| <a name="input_parent_signing_algorithm"></a> [parent\_signing\_algorithm](#input\_parent\_signing\_algorithm) | Signing algorithm of the parent CA in parent mode (the parent's own signing\_algorithm output). Required because the data source does not expose it. | `string` | `null` | no |
| <a name="input_path_length"></a> [path\_length](#input\_path\_length) | Path length constraint on a subordinate certificate signed in parent mode. 0 means this CA can issue only end-entity certificates. | `number` | `0` | no |
| <a name="input_permanent_deletion_time_in_days"></a> [permanent\_deletion\_time\_in\_days](#input\_permanent\_deletion\_time\_in\_days) | Days the CA stays in PENDING\_DELETION, and can be restored, after destroy. | `number` | `30` | no |
| <a name="input_ram_allow_subordinate_ca_permission"></a> [ram\_allow\_subordinate\_ca\_permission](#input\_ram\_allow\_subordinate\_ca\_permission) | Allow a RAM permission that issues subordinate CA certificates. Such a permission lets a consumer account build its own CA under this trust chain. | `bool` | `false` | no |
| <a name="input_ram_permission_arns"></a> [ram\_permission\_arns](#input\_ram\_permission\_arns) | RAM managed permission attached to the share. This decides which templates consumers can issue with. RAM allows one permission per resource type. Null uses the end-entity-only AWSRAMBlankEndEntityCertificateAPICSRPassthroughIssuanceCertificateAuthority. | `list(string)` | `null` | no |
| <a name="input_ram_principals"></a> [ram\_principals](#input\_ram\_principals) | RAM principals keyed by a stable name you choose, valued with 12-digit account IDs, OU ARNs or the organization ARN. Static keys let values come from resources created in the same apply. | `map(string)` | `{}` | no |
| <a name="input_ram_share_enabled"></a> [ram\_share\_enabled](#input\_ram\_share\_enabled) | Share this CA through AWS RAM. Mutually exclusive with resource\_policy. | `bool` | `false` | no |
| <a name="input_resource_policy"></a> [resource\_policy](#input\_resource\_policy) | Resource-based policy JSON for the CA, used when resource\_policy\_enabled is true. | `string` | `null` | no |
| <a name="input_resource_policy_enabled"></a> [resource\_policy\_enabled](#input\_resource\_policy\_enabled) | Attach resource\_policy to the CA with aws\_acmpca\_policy. The alternative to RAM; mutually exclusive with ram\_share\_enabled. A separate flag because a policy naming the CA ARN is unknown until apply. | `bool` | `false` | no |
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
| <a name="output_alarm_arns"></a> [alarm\_arns](#output\_alarm\_arns) | ARNs of the CloudWatch alarms created, keyed by alarm. |
| <a name="output_arn"></a> [arn](#output\_arn) | ARN of the certificate authority. |
| <a name="output_audit_report_bucket_name"></a> [audit\_report\_bucket\_name](#output\_audit\_report\_bucket\_name) | Audit report bucket name, or null when not created. |
| <a name="output_certificate"></a> [certificate](#output\_certificate) | PEM CA certificate, or null before install. |
| <a name="output_certificate_chain"></a> [certificate\_chain](#output\_certificate\_chain) | PEM chain above this CA, or null for a root or before install. |
| <a name="output_crl_bucket_arn"></a> [crl\_bucket\_arn](#output\_crl\_bucket\_arn) | CRL bucket ARN, or null when CRL is off. |
| <a name="output_crl_bucket_name"></a> [crl\_bucket\_name](#output\_crl\_bucket\_name) | CRL bucket name, or null when CRL is off. Known only after the bucket policy exists when the module creates the bucket. |
| <a name="output_crl_bucket_policy_json"></a> [crl\_bucket\_policy\_json](#output\_crl\_bucket\_policy\_json) | Bucket policy the CRL bucket needs. Apply it yourself when using an existing bucket (crl\_create\_bucket = false). |
| <a name="output_crl_bucket_regional_domain_name"></a> [crl\_bucket\_regional\_domain\_name](#output\_crl\_bucket\_regional\_domain\_name) | Regional domain name of the module-created CRL bucket, for a CDN origin, or null when not created. |
| <a name="output_crl_object_key"></a> [crl\_object\_key](#output\_crl\_object\_key) | S3 key AWS Private CA publishes the CRL to, or null when CRL is off. |
| <a name="output_crl_url"></a> [crl\_url](#output\_crl\_url) | CRL distribution point URL written into issued certificates, or null when CRL is off. |
| <a name="output_csr"></a> [csr](#output\_csr) | PEM certificate signing request of the CA. Hand this to the external signer in external mode. |
| <a name="output_id"></a> [id](#output\_id) | ID of the certificate authority (the last segment of the ARN, also the CRL file name). |
| <a name="output_issuer_policy_json"></a> [issuer\_policy\_json](#output\_issuer\_policy\_json) | Least-privilege IAM policy for roles that issue certificates, limited to issuer\_template\_names. |
| <a name="output_not_after"></a> [not\_after](#output\_not\_after) | End of validity of the installed CA certificate. Nothing alarms on this natively; monitor it (see README). |
| <a name="output_not_before"></a> [not\_before](#output\_not\_before) | Start of validity of the installed CA certificate. |
| <a name="output_ocsp_responder_hostname"></a> [ocsp\_responder\_hostname](#output\_ocsp\_responder\_hostname) | AWS-managed OCSP responder hostname that ocsp\_custom\_cname must resolve to. |
| <a name="output_ocsp_url"></a> [ocsp\_url](#output\_ocsp\_url) | OCSP URL written into issued certificates, or null when OCSP is off. |
| <a name="output_ram_share_arn"></a> [ram\_share\_arn](#output\_ram\_share\_arn) | ARN of the RAM resource share, or null when not shared through RAM. |
| <a name="output_read_only_policy_json"></a> [read\_only\_policy\_json](#output\_read\_only\_policy\_json) | Read-only IAM policy for the CA. |
| <a name="output_revoker_policy_json"></a> [revoker\_policy\_json](#output\_revoker\_policy\_json) | Least-privilege IAM policy for roles that revoke certificates. |
| <a name="output_signing_algorithm"></a> [signing\_algorithm](#output\_signing\_algorithm) | Signing algorithm of this CA. Pass it as parent\_signing\_algorithm to the module call of each child CA. |
| <a name="output_signing_mode"></a> [signing\_mode](#output\_signing\_mode) | Resolved signing mode: self, parent or external. |
| <a name="output_status"></a> [status](#output\_status) | CA status read after any install in this apply: PENDING\_CERTIFICATE until a certificate is installed, then ACTIVE or DISABLED. |
| <a name="output_template_arns"></a> [template\_arns](#output\_template\_arns) | Map of AWS Private CA template names to ARNs for the current partition. |
| <a name="output_type"></a> [type](#output\_type) | CA type, ROOT or SUBORDINATE. |
<!-- END_TF_DOCS -->

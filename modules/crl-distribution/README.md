# crl-distribution

Serves the CRL bucket of [terraform-aws-private-ca](../..) through CloudFront with origin access control, keeping the bucket private, and optionally creates Route 53 alias records for the CRL hostname.

```hcl
module "crl_distribution" {
  source = "sudo-terraform-aws-modules/private-ca/aws//modules/crl-distribution"

  name                        = "acme-pki"
  cname                       = "crl.pki.acme.example"
  bucket_arn                  = module.root.crl_bucket_arn
  bucket_regional_domain_name = module.root.crl_bucket_regional_domain_name
  acm_certificate_arn         = var.us_east_1_certificate_arn
}
```

Pass the `bucket_policy_json` output back to the CA module as `crl_bucket_additional_policy_json`; the CA module owns the bucket policy. HTTP is allowed on purpose because relying parties fetch CRLs over plain HTTP. CloudFront still requires a us-east-1 ACM certificate for the alias.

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
| [aws_cloudfront_cache_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_cache_policy) | resource |
| [aws_cloudfront_distribution.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution) | resource |
| [aws_cloudfront_origin_access_control.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_access_control) | resource |
| [aws_cloudfront_response_headers_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy) | resource |
| [aws_route53_record.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_iam_policy_document.bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_acm_certificate_arn"></a> [acm\_certificate\_arn](#input\_acm\_certificate\_arn) | ACM certificate in us-east-1 covering cname. CloudFront requires one for any alias, even when clients only use HTTP. | `string` | n/a | yes |
| <a name="input_bucket_arn"></a> [bucket\_arn](#input\_bucket\_arn) | ARN of the CRL bucket (crl\_bucket\_arn output of the root module). | `string` | n/a | yes |
| <a name="input_bucket_regional_domain_name"></a> [bucket\_regional\_domain\_name](#input\_bucket\_regional\_domain\_name) | Regional domain name of the CRL bucket (crl\_bucket\_regional\_domain\_name output of the root module). | `string` | n/a | yes |
| <a name="input_cache_default_ttl"></a> [cache\_default\_ttl](#input\_cache\_default\_ttl) | Default seconds CloudFront caches a CRL. Bounds how long a revocation stays invisible at the edge. | `number` | `300` | no |
| <a name="input_cache_max_ttl"></a> [cache\_max\_ttl](#input\_cache\_max\_ttl) | Maximum seconds CloudFront caches a CRL. | `number` | `900` | no |
| <a name="input_cname"></a> [cname](#input\_cname) | CRL hostname; must equal crl\_custom\_cname of the CA. | `string` | n/a | yes |
| <a name="input_create_route53_records"></a> [create\_route53\_records](#input\_create\_route53\_records) | Create A and AAAA alias records for cname in route53\_zone\_id. A separate flag so the zone ID may be unknown until apply. | `bool` | `false` | no |
| <a name="input_geo_restriction_locations"></a> [geo\_restriction\_locations](#input\_geo\_restriction\_locations) | ISO country codes allowed to fetch the CRL. Empty allows all. | `list(string)` | `[]` | no |
| <a name="input_logging_bucket_domain_name"></a> [logging\_bucket\_domain\_name](#input\_logging\_bucket\_domain\_name) | Domain name of a bucket for CloudFront standard logs. Null disables logging. | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Name for the origin access control and cache policy. Must be unique in the account. | `string` | n/a | yes |
| <a name="input_price_class"></a> [price\_class](#input\_price\_class) | CloudFront price class. | `string` | `"PriceClass_100"` | no |
| <a name="input_route53_zone_id"></a> [route53\_zone\_id](#input\_route53\_zone\_id) | Route 53 zone for the alias records when create\_route53\_records is true. | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the distribution. | `map(string)` | `{}` | no |
| <a name="input_web_acl_id"></a> [web\_acl\_id](#input\_web\_acl\_id) | WAF web ACL ARN to attach. Null attaches none. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bucket_policy_json"></a> [bucket\_policy\_json](#output\_bucket\_policy\_json) | Bucket policy statement granting this distribution read access. Pass it to crl\_bucket\_additional\_policy\_json of the root module. |
| <a name="output_distribution_arn"></a> [distribution\_arn](#output\_distribution\_arn) | CloudFront distribution ARN. |
| <a name="output_distribution_domain_name"></a> [distribution\_domain\_name](#output\_distribution\_domain\_name) | CloudFront domain name; point cname here when not using route53\_zone\_id. |
| <a name="output_distribution_id"></a> [distribution\_id](#output\_distribution\_id) | CloudFront distribution ID. |
<!-- END_TF_DOCS -->

locals {
  ocsp_responder_hostname = "ocsp.acm-pca.${local.region}.${local.dns_suffix}"
}

resource "aws_route53_record" "ocsp" {
  count = var.ocsp_create_route53_record ? 1 : 0

  zone_id = var.ocsp_route53_zone_id
  name    = var.ocsp_custom_cname
  type    = "CNAME"
  ttl     = 300
  records = [local.ocsp_responder_hostname]

  lifecycle {
    precondition {
      condition     = var.ocsp_enabled && var.ocsp_custom_cname != null && var.ocsp_route53_zone_id != null
      error_message = "ocsp_create_route53_record needs ocsp_enabled = true, ocsp_custom_cname and ocsp_route53_zone_id."
    }
  }
}

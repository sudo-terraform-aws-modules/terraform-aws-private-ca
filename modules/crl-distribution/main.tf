resource "aws_cloudfront_origin_access_control" "this" {
  name                              = var.name
  description                       = "CRL bucket access for ${var.cname}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Short TTLs: a cached CRL hides a revocation from relying parties for up to max_ttl.
resource "aws_cloudfront_cache_policy" "this" {
  name        = "${var.name}-crl"
  comment     = "CRL caching for ${var.cname}"
  min_ttl     = 0
  default_ttl = var.cache_default_ttl
  max_ttl     = var.cache_max_ttl

  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_brotli = false
    enable_accept_encoding_gzip   = false

    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }
  }
}

# HSTS is ignored on plain HTTP responses (RFC 6797), so CRL fetches over HTTP are
# unaffected. preload only matters if the domain is submitted to the preload list, which
# requires an HTTP to HTTPS redirect this distribution does not have.
resource "aws_cloudfront_response_headers_policy" "this" {
  name    = "${var.name}-crl"
  comment = "CRL response headers for ${var.cname}"

  security_headers_config {
    content_type_options {
      override = true
    }

    frame_options {
      frame_option = "DENY"
      override     = true
    }

    referrer_policy {
      referrer_policy = "no-referrer"
      override        = true
    }

    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = true
      override                   = true
    }
  }
}

resource "aws_cloudfront_distribution" "this" {
  enabled         = true
  is_ipv6_enabled = true
  comment         = "CRL distribution for ${var.cname}"
  aliases         = [var.cname]
  price_class     = var.price_class
  http_version    = "http2"
  web_acl_id      = var.web_acl_id

  origin {
    origin_id                = "crl-bucket"
    domain_name              = var.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  default_cache_behavior {
    target_origin_id = "crl-bucket"
    # Relying parties fetch CDPs over plain HTTP; requiring TLS would need revocation data
    # to validate the very connection that fetches it.
    viewer_protocol_policy     = "allow-all"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    cache_policy_id            = aws_cloudfront_cache_policy.this.id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id
    compress                   = false
  }

  # CloudFront refuses an alias without a certificate covering it, even for HTTP-only use.
  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  restrictions {
    geo_restriction {
      restriction_type = length(var.geo_restriction_locations) == 0 ? "none" : "whitelist"
      locations        = var.geo_restriction_locations
    }
  }

  dynamic "logging_config" {
    for_each = var.logging_bucket_domain_name == null ? [] : [var.logging_bucket_domain_name]

    content {
      bucket          = logging_config.value
      prefix          = "cloudfront/${var.name}/"
      include_cookies = false
    }
  }

  tags = var.tags
}

data "aws_iam_policy_document" "bucket" {
  statement {
    sid       = "AllowCloudFrontCrlRead"
    actions   = ["s3:GetObject"]
    resources = ["${var.bucket_arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this.arn]
    }
  }
}

resource "aws_route53_record" "this" {
  for_each = var.create_route53_records ? toset(["A", "AAAA"]) : toset([])

  zone_id = var.route53_zone_id
  name    = var.cname
  type    = each.value

  lifecycle {
    precondition {
      condition     = var.route53_zone_id != null
      error_message = "route53_zone_id is required when create_route53_records is true."
    }
  }

  alias {
    name                   = aws_cloudfront_distribution.this.domain_name
    zone_id                = aws_cloudfront_distribution.this.hosted_zone_id
    evaluate_target_health = false
  }
}

variable "name" {
  description = "Name for the origin access control and cache policy. Must be unique in the account."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{1,56}$", var.name))
    error_message = "name must be 1 to 56 letters, digits or hyphens."
  }
}

variable "cname" {
  description = "CRL hostname; must equal crl_custom_cname of the CA."
  type        = string
}

variable "bucket_arn" {
  description = "ARN of the CRL bucket (crl_bucket_arn output of the root module)."
  type        = string
}

variable "bucket_regional_domain_name" {
  description = "Regional domain name of the CRL bucket (crl_bucket_regional_domain_name output of the root module)."
  type        = string
}

variable "acm_certificate_arn" {
  description = "ACM certificate in us-east-1 covering cname. CloudFront requires one for any alias, even when clients only use HTTP."
  type        = string
}

variable "create_route53_records" {
  description = "Create A and AAAA alias records for cname in route53_zone_id. A separate flag so the zone ID may be unknown until apply."
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Route 53 zone for the alias records when create_route53_records is true."
  type        = string
  default     = null
}

variable "price_class" {
  description = "CloudFront price class."
  type        = string
  default     = "PriceClass_100"

  validation {
    condition     = contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], var.price_class)
    error_message = "price_class must be PriceClass_All, PriceClass_200 or PriceClass_100."
  }
}

variable "cache_default_ttl" {
  description = "Default seconds CloudFront caches a CRL. Bounds how long a revocation stays invisible at the edge."
  type        = number
  default     = 300
}

variable "cache_max_ttl" {
  description = "Maximum seconds CloudFront caches a CRL."
  type        = number
  default     = 900
}

variable "web_acl_id" {
  description = "WAF web ACL ARN to attach. Null attaches none."
  type        = string
  default     = null
}

variable "logging_bucket_domain_name" {
  description = "Domain name of a bucket for CloudFront standard logs. Null disables logging."
  type        = string
  default     = null
}

variable "geo_restriction_locations" {
  description = "ISO country codes allowed to fetch the CRL. Empty allows all."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to the distribution."
  type        = map(string)
  default     = {}
}

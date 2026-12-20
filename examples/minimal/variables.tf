variable "region" {
  description = "Region for both CAs and the CRL bucket."
  type        = string
  default     = "eu-west-1"
}

variable "account_id" {
  description = "Sandbox account ID; the provider refuses any other account."
  type        = string
}

variable "name_prefix" {
  description = "Lowercase prefix for CA and resource names."
  type        = string
  default     = "example"
}

variable "organization" {
  description = "Organization in the CA subjects."
  type        = string
  default     = "Example Corp"
}

variable "country" {
  description = "Two-letter country code in the CA subjects."
  type        = string
  default     = "SA"
}

variable "domain_name" {
  description = "DNS zone the CRL hostname crl.<domain_name> lives in."
  type        = string
}

variable "route53_zone_id" {
  description = "Route 53 zone for domain_name."
  type        = string
}

variable "cloudfront_certificate_arn" {
  description = "Issued ACM certificate in us-east-1 covering crl.<domain_name>."
  type        = string
}

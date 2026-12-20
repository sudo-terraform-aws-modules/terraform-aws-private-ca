variable "region" {
  description = "Region for both CAs."
  type        = string
  default     = "eu-west-1"
}

variable "root_account_id" {
  description = "Account A, which holds the root CA."
  type        = string
}

variable "root_account_role_arn" {
  description = "Role in account A that Terraform assumes."
  type        = string
}

variable "issuing_account_id" {
  description = "Account B, which holds the issuing CA."
  type        = string
}

variable "name_prefix" {
  description = "Lowercase prefix for resource names."
  type        = string
  default     = "acme"
}

variable "organization" {
  description = "Organization in the CA subjects."
  type        = string
  default     = "Acme"
}

variable "country" {
  description = "Two-letter country code in the CA subjects."
  type        = string
  default     = "SA"
}

variable "state" {
  description = "State or province in the CA subjects."
  type        = string
  default     = "Makkah"
}

variable "locality" {
  description = "Locality in the CA subjects."
  type        = string
  default     = "Jeddah"
}

variable "domain_name" {
  description = "Domain the crl-root, crl-issuing and ocsp hostnames live under."
  type        = string
}

variable "root_account_route53_zone_id" {
  description = "Route 53 zone for domain_name reachable from account A. Null skips the root CRL record."
  type        = string
  default     = null
}

variable "issuing_account_route53_zone_id" {
  description = "Route 53 zone for domain_name in account B."
  type        = string
}

variable "root_cloudfront_certificate_arn" {
  description = "ACM certificate in us-east-1 of account A covering crl-root.<domain_name>."
  type        = string
}

variable "issuing_cloudfront_certificate_arn" {
  description = "ACM certificate in us-east-1 of account B covering crl-issuing.<domain_name>."
  type        = string
}

variable "root_alarm_sns_topic_arn" {
  description = "SNS topic in account A for root CRL alarms."
  type        = string
  default     = null
}

variable "access_log_bucket" {
  description = "Existing bucket in account B for S3 access logs of the issuing CRL bucket."
  type        = string
  default     = null
}

variable "consumer_ou_arn" {
  description = "OU ARN whose accounts may issue end-entity certificates from the issuing CA."
  type        = string
}

variable "tags" {
  description = "Tags for all resources."
  type        = map(string)
  default     = {}
}

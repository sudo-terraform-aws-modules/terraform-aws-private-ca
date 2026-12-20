variable "region" {
  description = "Region for the CA."
  type        = string
  default     = "eu-west-1"
}

variable "account_id" {
  description = "Account ID; the provider refuses any other account."
  type        = string
}

variable "name_prefix" {
  description = "Lowercase prefix for resource names."
  type        = string
  default     = "example"
}

variable "organization" {
  description = "Organization in the CA subject."
  type        = string
  default     = "Example Corp"
}

variable "country" {
  description = "Two-letter country code in the CA subject."
  type        = string
  default     = "SA"
}

variable "crl_custom_cname" {
  description = "CRL hostname for this CA."
  type        = string
}

variable "certificate" {
  description = "PEM certificate signed by the offline root. Null in phase 1."
  type        = string
  default     = null
}

variable "certificate_chain" {
  description = "PEM chain of the offline root. Null in phase 1."
  type        = string
  default     = null
}

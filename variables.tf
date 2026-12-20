################################################################################
# Certificate authority
################################################################################

variable "type" {
  description = "CA type: ROOT or SUBORDINATE. Changing it replaces the CA."
  type        = string

  validation {
    condition     = contains(["ROOT", "SUBORDINATE"], var.type)
    error_message = "type must be ROOT or SUBORDINATE."
  }
}

variable "key_algorithm" {
  description = "Key algorithm of the CA private key. ML_DSA_* needs a provider version that accepts it (verified on 6.75.0). Changing it replaces the CA."
  type        = string

  validation {
    condition = contains([
      "RSA_2048", "RSA_3072", "RSA_4096",
      "EC_prime256v1", "EC_secp384r1", "EC_secp521r1",
      "ML_DSA_44", "ML_DSA_65", "ML_DSA_87",
    ], var.key_algorithm)
    error_message = "key_algorithm must be one of RSA_2048, RSA_3072, RSA_4096, EC_prime256v1, EC_secp384r1, EC_secp521r1, ML_DSA_44, ML_DSA_65, ML_DSA_87."
  }
}

variable "signing_algorithm" {
  description = "Algorithm the CA signs with. Must match the key family: SHA*WITHRSA for RSA, SHA*WITHECDSA for EC, the same ML_DSA_* level for ML-DSA. Null derives it from key_algorithm. Changing it replaces the CA."
  type        = string
  default     = null

  validation {
    condition = var.signing_algorithm == null ? true : contains([
      "SHA256WITHRSA", "SHA384WITHRSA", "SHA512WITHRSA",
      "SHA256WITHECDSA", "SHA384WITHECDSA", "SHA512WITHECDSA",
      "ML_DSA_44", "ML_DSA_65", "ML_DSA_87",
    ], var.signing_algorithm)
    error_message = "signing_algorithm must be one of SHA256WITHRSA, SHA384WITHRSA, SHA512WITHRSA, SHA256WITHECDSA, SHA384WITHECDSA, SHA512WITHECDSA, ML_DSA_44, ML_DSA_65, ML_DSA_87."
  }
}

variable "subject" {
  description = "X.500 subject of the CA certificate. common_name is required. Changing any field replaces the CA."
  type = object({
    common_name                  = string
    organization                 = optional(string)
    organizational_unit          = optional(string)
    country                      = optional(string)
    state                        = optional(string)
    locality                     = optional(string)
    distinguished_name_qualifier = optional(string)
    generation_qualifier         = optional(string)
    given_name                   = optional(string)
    initials                     = optional(string)
    pseudonym                    = optional(string)
    surname                      = optional(string)
    title                        = optional(string)
  })

  validation {
    condition     = length(var.subject.common_name) > 0 && length(var.subject.common_name) <= 64
    error_message = "subject.common_name must be 1 to 64 characters."
  }

  validation {
    condition     = var.subject.country == null ? true : can(regex("^[A-Z]{2}$", var.subject.country))
    error_message = "subject.country must be a two-letter ISO 3166 code in upper case."
  }
}

variable "usage_mode" {
  description = "GENERAL_PURPOSE or SHORT_LIVED_CERTIFICATE. Short-lived caps certificate validity at 7 days and must run with CRL and OCSP off. Fixed at creation: the provider (6.75.0) neither replaces the CA nor applies a change, it shows a permanent in-place diff."
  type        = string
  default     = "GENERAL_PURPOSE"

  validation {
    condition     = contains(["GENERAL_PURPOSE", "SHORT_LIVED_CERTIFICATE"], var.usage_mode)
    error_message = "usage_mode must be GENERAL_PURPOSE or SHORT_LIVED_CERTIFICATE."
  }
}

variable "key_storage_security_standard" {
  description = "HSM standard for the CA key. CCPC_LEVEL_1_OR_HIGHER is accepted only in the aws-cn partition, where FIPS 140-2 Level 3 is not offered."
  type        = string
  default     = "FIPS_140_2_LEVEL_3_OR_HIGHER"

  validation {
    condition     = contains(["FIPS_140_2_LEVEL_3_OR_HIGHER", "CCPC_LEVEL_1_OR_HIGHER"], var.key_storage_security_standard)
    error_message = "key_storage_security_standard must be FIPS_140_2_LEVEL_3_OR_HIGHER or CCPC_LEVEL_1_OR_HIGHER."
  }
}

variable "permanent_deletion_time_in_days" {
  description = "Days the CA stays in PENDING_DELETION, and can be restored, after destroy."
  type        = number
  default     = 30

  validation {
    condition     = var.permanent_deletion_time_in_days >= 7 && var.permanent_deletion_time_in_days <= 30
    error_message = "permanent_deletion_time_in_days must be between 7 and 30."
  }
}

variable "enabled" {
  description = "Whether the CA is enabled. Disable an offline-style root after it has signed its subordinates; re-enable it for each subordinate renewal. Create the CA enabled and disable it in a later apply."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to every taggable resource the module creates."
  type        = map(string)
  default     = {}
}

################################################################################
# CA certificate signing
################################################################################

variable "signing_mode" {
  description = "How the CA certificate is obtained. self: ROOT signs its own certificate. parent: a parent CA reachable through the aws.issuer provider signs it. external: the CSR is exported and an offline CA signs it; pass the result in certificate and certificate_chain. Null means self for ROOT and parent for SUBORDINATE."
  type        = string
  default     = null

  validation {
    condition     = var.signing_mode == null ? true : contains(["self", "parent", "external"], var.signing_mode)
    error_message = "signing_mode must be self, parent or external."
  }
}

variable "validity" {
  description = "Validity of the CA certificate. Changing it issues and installs a new certificate with the same key (renewal); see the README before doing so for a subordinate. Null means 10 YEARS for ROOT and 5 YEARS for SUBORDINATE."
  type = object({
    type  = string
    value = string
  })
  default = null

  validation {
    condition     = var.validity == null ? true : contains(["DAYS", "MONTHS", "YEARS", "ABSOLUTE", "END_DATE"], var.validity.type)
    error_message = "validity.type must be DAYS, MONTHS, YEARS, ABSOLUTE or END_DATE."
  }
}

variable "path_length" {
  description = "Path length constraint on a subordinate certificate signed in parent mode. 0 means this CA can issue only end-entity certificates."
  type        = number
  default     = 0

  validation {
    condition     = contains([0, 1, 2, 3], var.path_length)
    error_message = "path_length must be 0, 1, 2 or 3."
  }
}

variable "parent_ca_arn" {
  description = "ARN of the parent CA that signs this CA in parent mode. Reached through the aws.issuer provider."
  type        = string
  default     = null
}

variable "parent_signing_algorithm" {
  description = "Signing algorithm of the parent CA in parent mode (the parent's own signing_algorithm output). Required because the data source does not expose it."
  type        = string
  default     = null
}

variable "certificate" {
  description = "PEM CA certificate signed by an external CA. Leave null on the first apply in external mode, then set it with certificate_chain to install. Must be known at plan (a literal, file or variable), because it decides whether the install resource exists."
  type        = string
  default     = null
}

variable "certificate_chain" {
  description = "PEM chain of the external issuer, up to its root, that goes with certificate."
  type        = string
  default     = null
}

################################################################################
# Certificate authority
################################################################################

variable "name" {
  description = "Short lowercase name for this CA, used for the RAM share, alarms, EventBridge rules and default bucket names. Include a generation suffix (for example acme-issuing-g1) so a rotation is a new CA, not a replacement."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,30}[a-z0-9]$", var.name))
    error_message = "name must be 2 to 32 characters of lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }
}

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

################################################################################
# Revocation: CRL
################################################################################

variable "crl_enabled" {
  description = "Publish a CRL to S3. Requires crl_custom_cname so the S3 hostname never lands in issued certificates."
  type        = bool
  default     = true
}

variable "crl_expiration_in_days" {
  description = "Validity of each CRL. AWS Private CA regenerates it before expiry."
  type        = number
  default     = 7

  validation {
    condition     = var.crl_expiration_in_days >= 1 && var.crl_expiration_in_days <= 5000
    error_message = "crl_expiration_in_days must be between 1 and 5000."
  }
}

variable "crl_custom_cname" {
  description = "Hostname written into the CRL distribution point of every certificate, for example crl.pki.example.com. Without a scheme or path."
  type        = string
  default     = null

  validation {
    condition     = var.crl_custom_cname == null ? true : can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$", var.crl_custom_cname))
    error_message = "crl_custom_cname must be a lowercase DNS name without scheme or path."
  }
}

variable "crl_custom_path" {
  description = "Object prefix for the CRL in the bucket and in the distribution point URL. Null uses the service default (crl)."
  type        = string
  default     = null
}

variable "crl_create_bucket" {
  description = "Create the CRL bucket. Set false and pass crl_s3_bucket_name to use an existing bucket, which must be in the CA Region (not checked at plan); apply crl_bucket_policy_json to it yourself unless another module call manages it."
  type        = bool
  default     = true
}

variable "crl_s3_bucket_name" {
  description = "CRL bucket name. Null with crl_create_bucket derives <name>-crl-<account_id>."
  type        = string
  default     = null
}

variable "crl_bucket_noncurrent_version_expiration_days" {
  description = "Days to keep superseded CRL object versions."
  type        = number
  default     = 90
}

variable "crl_bucket_access_log_enabled" {
  description = "Send S3 server access logs for the created CRL bucket to crl_bucket_access_log_bucket. A separate flag so the bucket name may be unknown until apply."
  type        = bool
  default     = false
}

variable "crl_bucket_access_log_bucket" {
  description = "Existing bucket that receives S3 server access logs for the CRL bucket when crl_bucket_access_log_enabled is true."
  type        = string
  default     = null
}

variable "crl_bucket_additional_policy_json" {
  description = "Extra bucket policy JSON merged into the created CRL bucket policy, for example the bucket_policy_json output of modules/crl-distribution."
  type        = string
  default     = null
}

variable "crl_bucket_force_destroy" {
  description = "Allow destroy to delete a CRL bucket that still holds objects. Keep false outside sandboxes."
  type        = bool
  default     = false
}

################################################################################
# Revocation: OCSP
################################################################################

variable "ocsp_enabled" {
  description = "Enable the AWS-managed OCSP responder. It is public; clients without an internet path cannot reach it."
  type        = bool
  default     = false
}

variable "ocsp_custom_cname" {
  description = "Hostname written into the AIA OCSP field instead of the AWS responder hostname."
  type        = string
  default     = null
}

variable "ocsp_create_route53_record" {
  description = "Create ocsp_custom_cname in ocsp_route53_zone_id as a CNAME to the AWS responder. A separate flag so the zone ID may be unknown until apply."
  type        = bool
  default     = false
}

variable "ocsp_route53_zone_id" {
  description = "Route 53 zone for the OCSP CNAME when ocsp_create_route53_record is true."
  type        = string
  default     = null
}

################################################################################
# Sharing
################################################################################

variable "ram_share_enabled" {
  description = "Share this CA through AWS RAM. Mutually exclusive with resource_policy."
  type        = bool
  default     = false
}

variable "ram_principals" {
  description = "RAM principals keyed by a stable name you choose, valued with 12-digit account IDs, OU ARNs or the organization ARN. Static keys let values come from resources created in the same apply."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for p in values(var.ram_principals) :
      can(regex("^[0-9]{12}$", p)) || can(regex("^arn:aws[a-z-]*:organizations::[0-9]{12}:(organization|ou)/o-[a-z0-9]{10,32}(/ou-[a-z0-9]{4,32}-[a-z0-9]{8,32})?$", p))
    ])
    error_message = "ram_principals entries must be 12-digit account IDs, OU ARNs or an organization ARN."
  }
}

variable "ram_permission_arns" {
  description = "RAM managed permission attached to the share. This decides which templates consumers can issue with. RAM allows one permission per resource type. Null uses the end-entity-only AWSRAMBlankEndEntityCertificateAPICSRPassthroughIssuanceCertificateAuthority."
  type        = list(string)
  default     = null

  validation {
    condition     = var.ram_permission_arns == null ? true : length(var.ram_permission_arns) == 1
    error_message = "ram_permission_arns must hold exactly one ARN: RAM allows one permission per resource type."
  }
}

variable "ram_allow_subordinate_ca_permission" {
  description = "Allow a RAM permission that issues subordinate CA certificates. Such a permission lets a consumer account build its own CA under this trust chain."
  type        = bool
  default     = false
}

variable "resource_policy_enabled" {
  description = "Attach resource_policy to the CA with aws_acmpca_policy. The alternative to RAM; mutually exclusive with ram_share_enabled. A separate flag because a policy naming the CA ARN is unknown until apply."
  type        = bool
  default     = false
}

variable "resource_policy" {
  description = "Resource-based policy JSON for the CA, used when resource_policy_enabled is true."
  type        = string
  default     = null
}

################################################################################
# ACM integration
################################################################################

variable "acm_renewal_permission_enabled" {
  description = "Grant acm.amazonaws.com IssueCertificate, GetCertificate and ListPermissions in this account so ACM can renew private certificates it issued from this CA."
  type        = bool
  default     = false
}

################################################################################
# IAM policy outputs
################################################################################

variable "issuer_template_names" {
  description = "Template names (for example EndEntityServerAuthCertificate/V1) the issuer policy output allows through the acm-pca:TemplateArn condition."
  type        = list(string)
  default     = ["EndEntityCertificate/V1"]

  validation {
    condition     = length(var.issuer_template_names) > 0 && alltrue([for t in var.issuer_template_names : can(regex("^[A-Za-z0-9_]+/V[0-9]+$", t))])
    error_message = "issuer_template_names must be non-empty and in the form Name/V1."
  }
}

################################################################################
# Monitoring
################################################################################

variable "alarms_enabled" {
  description = "Create CloudWatch alarms on MisconfiguredCRLBucket and missing CRLGenerated. Only applies when crl_enabled is true."
  type        = bool
  default     = true
}

variable "alarm_sns_topic_arn" {
  description = "SNS topic for alarm and OK notifications. Null creates alarms without actions."
  type        = string
  default     = null
}

variable "crl_generated_alarm_days" {
  description = "Days without a CRLGenerated datapoint before alarming. Null derives crl_expiration_in_days - 1, capped to 1..7."
  type        = number
  default     = null

  validation {
    condition     = var.crl_generated_alarm_days == null ? true : (var.crl_generated_alarm_days >= 1 && var.crl_generated_alarm_days <= 7)
    error_message = "crl_generated_alarm_days must be between 1 and 7 (CloudWatch evaluation range limit)."
  }
}

variable "event_types" {
  description = "AWS Private CA events to route through EventBridge: issuance, revocation, crl_generation."
  type        = list(string)
  default     = ["revocation", "crl_generation"]

  validation {
    condition     = alltrue([for e in var.event_types : contains(["issuance", "revocation", "crl_generation"], e)])
    error_message = "event_types entries must be issuance, revocation or crl_generation."
  }
}

variable "event_targets" {
  description = "EventBridge targets attached to every rule in event_types, keyed by a stable name. Null creates no rules."
  type = map(object({
    arn      = string
    role_arn = optional(string)
  }))
  default = null
}

################################################################################
# Audit reports
################################################################################

variable "audit_report_bucket_enabled" {
  description = "Create a bucket and policy that CreateCertificateAuthorityAuditReport can write to. Report generation is scheduled outside the module."
  type        = bool
  default     = false
}

variable "audit_report_bucket_name" {
  description = "Audit report bucket name. Null derives <name>-audit-<account_id>."
  type        = string
  default     = null
}

variable "audit_report_bucket_access_log_enabled" {
  description = "Send S3 server access logs for the audit report bucket to audit_report_bucket_access_log_bucket."
  type        = bool
  default     = false
}

variable "audit_report_bucket_access_log_bucket" {
  description = "Existing bucket that receives S3 server access logs for the audit report bucket when audit_report_bucket_access_log_enabled is true."
  type        = string
  default     = null
}

variable "audit_report_expiration_days" {
  description = "Days to keep audit reports. Null keeps them indefinitely."
  type        = number
  default     = null
}

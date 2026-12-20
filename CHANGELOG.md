# Changelog

All notable changes to this module are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the module uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- One AWS Private CA per module call: ROOT or SUBORDINATE, RSA, EC and ML-DSA keys, signing algorithm checked against the key family, full subject, general-purpose or short-lived mode, FIPS 140-2 Level 3 key storage by default.
- CA certificate signing in `self`, `parent` (cross-account through `aws.issuer`) and `external` (two-phase CSR export and import) modes, with validity as an input.
- CRL publishing to a module-created or existing bucket with Block Public Access, versioning, TLS-only and service-scoped bucket policy.
- `modules/crl-distribution`: CloudFront with origin access control and optional Route 53 records.
- OCSP with an optional Route 53 CNAME.
- RAM sharing with an end-entity-only default permission, or a resource policy, never both.
- ACM renewal permission, CloudWatch CRL alarms, EventBridge rules, audit report bucket.
- Issuer, revoker and read-only IAM policy outputs and a partition-aware template ARN map.
- Unit tests for every validation rule; trivy job in CI.

<!--
Group entries under Added, Changed, Deprecated, Removed, Fixed or Security, and drop the
headings you do not need. On release, rename this section to the version and date and add a
link for it at the bottom, for example:

## [1.0.0] - YYYY-MM-DD

### Added

- Initial release.

[1.0.0]: https://github.com/sudo-terraform-aws-modules/<repo>/releases/tag/v1.0.0
-->

locals {
  audit_bucket_name = coalesce(var.audit_report_bucket_name, "${var.name}-audit-${local.account_id}")
  audit_bucket_arn  = "arn:${local.partition}:s3:::${local.audit_bucket_name}"
}

data "aws_iam_policy_document" "audit_bucket" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  statement {
    sid       = "AllowAcmPcaAuditReportWrite"
    actions   = ["s3:PutObject", "s3:GetBucketAcl", "s3:GetBucketLocation"]
    resources = [local.audit_bucket_arn, "${local.audit_bucket_arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["acm-pca.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_acmpca_certificate_authority.this.arn]
    }
  }

  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.audit_bucket_arn, "${local.audit_bucket_arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = local.audit_bucket_name

  tags = local.tags
}

resource "aws_s3_bucket_public_access_block" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket                  = aws_s3_bucket.audit[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = aws_s3_bucket.audit[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = aws_s3_bucket.audit[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = aws_s3_bucket.audit[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = aws_s3_bucket.audit[0].id

  rule {
    id     = "abort-incomplete-uploads"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  dynamic "rule" {
    for_each = var.audit_report_expiration_days == null ? [] : [var.audit_report_expiration_days]

    content {
      id     = "expire-audit-reports"
      status = "Enabled"

      filter {}

      expiration {
        days = rule.value
      }

      noncurrent_version_expiration {
        noncurrent_days = rule.value
      }
    }
  }

  depends_on = [aws_s3_bucket_versioning.audit]
}

resource "aws_s3_bucket_logging" "audit" {
  count = var.audit_report_bucket_enabled && var.audit_report_bucket_access_log_enabled ? 1 : 0

  bucket        = aws_s3_bucket.audit[0].id
  target_bucket = var.audit_report_bucket_access_log_bucket
  target_prefix = "s3-access-logs/${local.audit_bucket_name}/"

  lifecycle {
    precondition {
      condition     = var.audit_report_bucket_access_log_bucket != null
      error_message = "audit_report_bucket_access_log_bucket is required when audit_report_bucket_access_log_enabled is true."
    }
  }
}

resource "aws_s3_bucket_policy" "audit" {
  count = var.audit_report_bucket_enabled ? 1 : 0

  bucket = aws_s3_bucket.audit[0].id
  policy = data.aws_iam_policy_document.audit_bucket[0].json

  depends_on = [aws_s3_bucket_public_access_block.audit]
}

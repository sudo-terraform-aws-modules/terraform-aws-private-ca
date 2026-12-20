locals {
  create_crl_bucket = var.crl_enabled && var.crl_create_bucket
  crl_bucket_name   = var.crl_create_bucket ? coalesce(var.crl_s3_bucket_name, "${var.name}-crl-${local.account_id}") : var.crl_s3_bucket_name
  crl_bucket_arn    = "arn:${local.partition}:s3:::${local.crl_bucket_name}"

  # ArnLike on the account's CAs rather than this CA's ARN: the policy must exist before
  # the CA, so the exact ARN is not known yet.
  acm_pca_source_arn = "arn:${local.partition}:acm-pca:${local.region}:${local.account_id}:certificate-authority/*"

  crl_path = coalesce(var.crl_custom_path, "crl")
}

data "aws_iam_policy_document" "crl_bucket" {
  source_policy_documents = var.crl_bucket_additional_policy_json == null ? [] : [var.crl_bucket_additional_policy_json]

  statement {
    sid       = "AllowAcmPcaCrlPublish"
    actions   = ["s3:PutObject", "s3:PutObjectAcl", "s3:GetBucketAcl", "s3:GetBucketLocation"]
    resources = [local.crl_bucket_arn, "${local.crl_bucket_arn}/*"]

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
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [local.acm_pca_source_arn]
    }
  }

  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.crl_bucket_arn, "${local.crl_bucket_arn}/*"]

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

resource "aws_s3_bucket" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket        = local.crl_bucket_name
  force_destroy = var.crl_bucket_force_destroy

  tags = local.tags
}

resource "aws_s3_bucket_public_access_block" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket                  = aws_s3_bucket.crl[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# BucketOwnerEnforced still accepts the bucket-owner-full-control ACL the service sends.
resource "aws_s3_bucket_ownership_controls" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket = aws_s3_bucket.crl[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket = aws_s3_bucket.crl[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket = aws_s3_bucket.crl[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket = aws_s3_bucket.crl[0].id

  rule {
    id     = "expire-noncurrent-crls"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.crl_bucket_noncurrent_version_expiration_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.crl]
}

resource "aws_s3_bucket_logging" "crl" {
  count = local.create_crl_bucket && var.crl_bucket_access_log_enabled ? 1 : 0

  bucket        = aws_s3_bucket.crl[0].id
  target_bucket = var.crl_bucket_access_log_bucket
  target_prefix = "s3-access-logs/${local.crl_bucket_name}/"
}

resource "aws_s3_bucket_policy" "crl" {
  count = local.create_crl_bucket ? 1 : 0

  bucket = aws_s3_bucket.crl[0].id
  policy = data.aws_iam_policy_document.crl_bucket.json

  depends_on = [aws_s3_bucket_public_access_block.crl]
}

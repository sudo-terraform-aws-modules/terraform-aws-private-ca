data "aws_iam_policy_document" "issuer" {
  statement {
    sid       = "IssueWithAllowedTemplates"
    actions   = ["acm-pca:IssueCertificate"]
    resources = [aws_acmpca_certificate_authority.this.arn]

    condition {
      test     = "ArnEquals"
      variable = "acm-pca:TemplateArn"
      values   = [for t in var.issuer_template_names : "${local.template_arn_prefix}/${t}"]
    }
  }

  statement {
    sid = "RetrieveIssued"
    actions = [
      "acm-pca:GetCertificate",
      "acm-pca:GetCertificateAuthorityCertificate",
      "acm-pca:DescribeCertificateAuthority",
    ]
    resources = [aws_acmpca_certificate_authority.this.arn]
  }
}

data "aws_iam_policy_document" "revoker" {
  statement {
    sid = "Revoke"
    actions = [
      "acm-pca:RevokeCertificate",
      "acm-pca:GetCertificate",
      "acm-pca:DescribeCertificateAuthority",
    ]
    resources = [aws_acmpca_certificate_authority.this.arn]
  }
}

data "aws_iam_policy_document" "read_only" {
  statement {
    sid = "ReadOnly"
    actions = [
      "acm-pca:DescribeCertificateAuthority",
      "acm-pca:DescribeCertificateAuthorityAuditReport",
      "acm-pca:GetCertificate",
      "acm-pca:GetCertificateAuthorityCertificate",
      "acm-pca:GetCertificateAuthorityCsr",
      "acm-pca:GetPolicy",
      "acm-pca:ListPermissions",
      "acm-pca:ListTags",
    ]
    resources = [aws_acmpca_certificate_authority.this.arn]
  }
}

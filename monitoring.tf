locals {
  create_crl_alarms = var.alarms_enabled && var.crl_enabled
  alarm_actions     = var.alarm_sns_topic_arn == null ? [] : [var.alarm_sns_topic_arn]

  # Alarm before the current CRL expires, within CloudWatch's 7-day evaluation range.
  crl_generated_alarm_days = coalesce(var.crl_generated_alarm_days, min(7, max(1, var.crl_expiration_in_days - 1)))

  event_detail_types = {
    issuance       = "ACM Private CA Certificate Issuance"
    revocation     = "ACM Private CA Certificate Revocation"
    crl_generation = "ACM Private CA CRL Generation"
  }
  event_rules = var.event_targets == null ? {} : { for e in var.event_types : e => local.event_detail_types[e] }

  event_rule_targets = {
    for pair in setproduct(keys(local.event_rules), keys(coalesce(var.event_targets, {}))) :
    "${pair[0]}/${pair[1]}" => { rule = pair[0], target = pair[1] }
  }
}

resource "aws_cloudwatch_metric_alarm" "misconfigured_crl_bucket" {
  count = local.create_crl_alarms ? 1 : 0

  alarm_name          = "${var.name}-pca-misconfigured-crl-bucket"
  alarm_description   = "AWS Private CA could not write the CRL to S3. Check the bucket policy, Region and Block Public Access settings; CRL publishing is stopped until fixed."
  namespace           = "AWS/ACMPrivateCA"
  metric_name         = "MisconfiguredCRLBucket"
  dimensions          = { PrivateCAArn = aws_acmpca_certificate_authority.this.arn }
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  tags = local.tags
}

resource "aws_cloudwatch_metric_alarm" "crl_not_generated" {
  count = local.create_crl_alarms ? 1 : 0

  alarm_name          = "${var.name}-pca-crl-not-generated"
  alarm_description   = "No CRLGenerated datapoint for ${local.crl_generated_alarm_days} day(s). The published CRL will expire and relying parties that hard-fail on revocation will reject certificates."
  namespace           = "AWS/ACMPrivateCA"
  metric_name         = "CRLGenerated"
  dimensions          = { PrivateCAArn = aws_acmpca_certificate_authority.this.arn }
  statistic           = "Sum"
  period              = 86400
  evaluation_periods  = local.crl_generated_alarm_days
  datapoints_to_alarm = local.crl_generated_alarm_days
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  tags = local.tags
}

resource "aws_cloudwatch_event_rule" "this" {
  for_each = local.event_rules

  name        = "${var.name}-pca-${replace(each.key, "_", "-")}"
  description = "${each.value} events for ${var.name}"
  event_pattern = jsonencode({
    source        = ["aws.acm-pca"]
    "detail-type" = [each.value]
    resources     = [aws_acmpca_certificate_authority.this.arn]
  })

  tags = local.tags
}

resource "aws_cloudwatch_event_target" "this" {
  for_each = local.event_rule_targets

  rule      = aws_cloudwatch_event_rule.this[each.value.rule].name
  target_id = each.value.target
  arn       = var.event_targets[each.value.target].arn
  role_arn  = var.event_targets[each.value.target].role_arn
}

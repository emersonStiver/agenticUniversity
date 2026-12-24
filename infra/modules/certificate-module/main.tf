  resource "aws_acm_certificate" "this" {
  domain_name               = var.domain_name
  subject_alternative_names = var.alternative_domains
  validation_method         = "DNS"
  key_algorithm             = "EC_prime256v1"
  options {
    export = "DISABLED"
  }
  tags = var.tags
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "this" {
  for_each        = { for r in aws_acm_certificate.this.domain_validation_options : r.domain_name => r } #we transform it from a set(objcect) to a map(objects) bc for_each only takes a set(string) or map
  zone_id         = var.zone_id
  name            = each.value.resource_record_name
  type            = each.value.resource_record_type
  records         = [each.value.resource_record_value]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "this" {
  certificate_arn         = aws_acm_certificate.this.arn
  validation_record_fqdns = [for r in aws_route53_record.this : r.fqdn]
}
resource "aws_route53_record" "route53_records" {
  for_each = var.hosted_zone_records
  zone_id  = var.hosted_zone_id
  type     = each.value.type
  name     = each.key

  ttl     = each.value.ttl     #if null, then they won't be included
  records = each.value.records # if null, then, they won't be included

  dynamic "alias" { #the only way to include a conditional  block
    for_each = each.value.alias == null ? [] : [each.vale.alias]
    content {
      name                   = alias.value.name
      zone_id                = alias.value.zone_id
      evaluate_target_health = true
    }
  }
}
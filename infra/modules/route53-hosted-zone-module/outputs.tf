output "hosted_zone_id" {
  value = aws_route53_zone.this.id
}

output "hosted_zone_domain_name" {
  value = aws_route53_zone.this.name
}

output "nameservers" {
  value = aws_route53_zone.this.name_servers
}
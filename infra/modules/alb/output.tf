output "vpc_origin" {
  value       = aws_cloudfront_vpc_origin.cf-alb-conenction.id
  description = "This is the id for the connection pipeline that cloudfront will use to connect to the ALB"
}

output "alb_dns_name" {
  value       = aws_lb.this.dns_name
  description = "url to the alb"
}

output "alb_arn" {
  value = aws_lb.this.arn
}

output "alb_sg_id" {
  value = aws_security_group.alb_sg.id
}
output "web_acl_id" {
  value = aws_waf_web_acl.this.arn
  description = "The ARN of the WEB ACL instance created"
}
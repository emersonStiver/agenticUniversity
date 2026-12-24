# ---------------------------------------------------- Certificate ----------------------------------------------------
variable "certificate_arn" {
  type        = string
  description = "ARN of the certificate used in the account"
}

# ---------------------------------------------------- DNS CONFIGURATION -------------------------------------------------
variable "hosted_zone_id" {
  type        = string
  description = "the zone id for this account"
}

variable "subdomain_name" {
  type        = set(string)
  description = "When user asks Host: 'app.example.com' by hitting the cloudfront ip, this will let CF know what distribution corresponds to this domain name"
}


# ---------------------------------------------------- DISTRIBUTION CONFIG ----------------------------------------------------
#DISTRIBUTION CONFIG
variable "custom_tags" {
  type        = map(string)
  description = "A map of tags to apply to the resource"
  default     = {}
}

variable "web_acl_id"{
  type = string
  description = "The ARN of the Web Application Filter (WAF) that will be attached to this cloudfront distribution"
  default = null
}

# ORIGINS
variable "alb_dns_name" {
  type = string
}

variable "alb_arn" {
  type        = string
  description = "ARN of the application load balancer origin"
}

variable "vpc_origin_id" {
  type        = string
  description = "This is the id for the connection pipeline that cloudfront will use to connect to the ALB"
}

variable "frontend_bucket_domain_name" {
  type        = string
  description = "The endpoint for the s3 bucket"
}

variable "frontend_bucket_id" {
  type        = string
  description = "The ID of the s3 bucket"
}


# FRONTEND BUCKET POLICY
variable "bucket_resource_based_policy" {
  type = list(object({
    sid     = string
    actions = list(string)
    effect  = string
    principal = object({
      type        = string
      identifiers = list(string)
    })
    resources  = optional(list(string), ["*"]) #Bucket level resource and Bucket Object level resource
    conditions = optional(map(map(list(string))), {})
  }))
  description = "List of resource-based policies for the bucket. Omit or set to null to disable."
  default     = null
}
# Condition = {
#    StringEquals = {
#     "AWS:SourceArn" = aws_cloudfront_distribution.this.arn
#   }
# }
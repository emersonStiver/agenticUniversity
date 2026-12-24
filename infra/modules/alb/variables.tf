variable "vpc_id" {
  type        = string
  description = "VPC where the load balancer will be deployed"
}

variable "certificate_arn" {
  type        = string
  description = "ARN of the certificate used in the account"
}

variable "subnets" {
  type        = set(string)
  description = "subnets where the load balancer nodes will be deployed"
}

variable "security-groups" {
  type        = set(string)
  description = "security groups that will exist at the ENI to control traffic coming into the alb and traffic leaving"
}

variable "subdomain_name" {
  type        = string
  description = "The hostname passed from cloudfront "
}
variable "alternative_domain_names" {
  type        = set(string)
  description = "alternative wildcars for the subdomain"
}
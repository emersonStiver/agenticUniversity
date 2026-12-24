
# User Pool Variables
variable "user_pool_name" {
  type = string
  description = "User pool name"
}

# User Pool Client Variables

variable "user_pool_client_name" {
  type = string
  description = "User pool client name"
}

variable "user_pool_client_callback_urls" {
  type = list(string)
  description = "User pool client callback URLs"
}

variable "user_pool_client_logout_urls" {
  type = list(string)
  description = "User pool client logout URLs"
}

# Resource Server Variables

variable "user_pool_resource_server_name" {
  type = string
  description = "User pool resource server name"
}

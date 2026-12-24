resource "aws_cognito_user_pool" "authorization_server" {
  ## Pool Settings
  name = var.user_pool_name
  user_pool_tier = "ESSENTIALS"

  ## User Directory
  username_attributes = [ "email" ]
  auto_verified_attributes = [ "email" ]
  username_configuration {
    case_sensitive = false
  }
  schema {
    name = "testAttribute"
    attribute_data_type = "String"
    required = true
    developer_only_attribute = false
    mutable = true
    string_attribute_constraints {
      min_length = 1
      max_length = 2048
    }
  }
  

  ## Communication Channel
  email_configuration {
    email_sending_account = "COGNITO_DEFAULT"
  }
  
  ## Verification Flow
  verification_message_template {
    default_email_option = "CONFIRM_WITH_CODE"
    email_subject = "Your verification code"
    email_message = "Your verification code is {####}"
  }

  ## Authentication Flow
  #First Factor Authentication
  password_policy {
    minimum_length = 10
  }

  #Second Factor Authentication
  mfa_configuration = "ON"
  software_token_mfa_configuration {
    enabled = true
  }

}

resource "aws_cognito_user_pool_domain" "authorization_server_domain_name" {
  domain = "auth"
  user_pool_id = aws_cognito_user_pool.authorization_server.id
}

resource "aws_cognito_user_pool_client" "bff_security" {
  user_pool_id = aws_cognito_user_pool.authorization_server.id
  name = var.user_pool_client_name

  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows = ["code"]
  allowed_oauth_scopes = ["openid", "profile", "email", "catalog-service"]
  callback_urls = var.user_pool_client_callback_urls
  logout_urls = var.user_pool_client_logout_urls
  supported_identity_providers = ["COGNITO"]

  access_token_validity = 1
  id_token_validity = 1
  refresh_token_validity = 10
  token_validity_units {
    access_token = "hours"
    refresh_token = "days"
    id_token = "hours"
  }
}

resource "aws_cognito_resource_server" "catalog_service" {
  user_pool_id = aws_cognito_user_pool.authorization_server.id
  name = var.user_pool_resource_server_name
  identifier = "https://emersontavera.lat/catalog-service"
  scope {
    scope_name = "read"
    scope_description = "Read access to catalog items"
  }
  scope {
    scope_name = "write"
    scope_description = "Create and updatecatalog service"
  }
  scope {
    scope_name = "delete"
    scope_description = "Delete catalog items"
  }
}
variable "domain_name" {
  type        = string
  description = "The domain name(s) for which the certificate is valid."
}

variable "zone_id" {
  type        = string
  description = "hosted zone for the account"
}

variable "alternative_domains" {
  type        = set(string)
  description = "Alternative domain names for which the certificate is valid."
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the certificate."
}



#Set of objects
#[
#domain_name: dev.emerson.link
#resource_record_name: "_a1b2c3d4e5f6.dev.emerson.link."
#resource_record_value: _acme-challenge.emerson.link.jkasdjflsd32
#resource_record_type: CNAME
#]

#FQDN Fully qualified domain name, waits until cert shows as issued
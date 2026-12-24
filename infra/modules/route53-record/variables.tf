variable "hosted_zone_id" {
  type        = string
  description = "Existing public zone to add the records to"
}


variable "hosted_zone_records" {
  type = map(object({
    type = string

    alias = optional(object({
      name    = string
      zone_id = string
    }))

    ttl     = optional(number)
    records = optional(list(string))

  }))
  description = "A map of subdomains to their respective delegation nameservers"
  default     = {}
  validation {
    condition     = alltrue([for r in values(var.hosted_zone_records) : (r.alias == null) != (r.records == null)])
    error_message = "Either alias or records have to be set "
  }
}
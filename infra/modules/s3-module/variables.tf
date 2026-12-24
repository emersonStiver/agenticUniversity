variable "bucket_name" {
  type        = string
  description = "Bucket name"
}

variable "tags" {
  type = map(object({
    key   = string
    value = string
  }))
}


variable "bucket_versioning_enabled" {
  type        = bool
  description = "Flag to enable versioning"
  default     = false
}

variable "bucket_lock_configuration" {
  type = object({
    mode = string
    days = number
  })
  description = "Configuration for the retention API"
  default     = null
}

variable "bucket_encryption" {
  type = object({
    ServerSideAlgorithm = optional(string, "AES256")
    SSEKmsKeyId         = optional(string, null)
    BucketKeyEnabled    = optional(bool, false)
  })
  default = {}
}


variable "bucket_lifecycle" {

  type = list(object({
    id     = string
    status = optional(string, "Enabled")

    expiration = optional(object({
      days = number
    }))

    noncurrent_expiration = optional(object({
      days = number
    }))

    transitions = optional(list(object({
      days          = number
      storage_class = string
    })))

    noncurrent_transitions = optional(list(object({
      days          = number
      storage_class = string
    })))

  }))
  description = "List of lifecycle rules for the bucket"
  default     = []
}

variable "bucket_website" {
  type = object({
    index_document = optional(string, "index.html")
    error_document = optional(string, "error.html")
  })
  description = "Configuration block for the bucket website. Omit or set to null to disable. Requires public access blocking to be lifted."
  default     = null
}

variable "bucket_public_access" {
  type = object({
    BlockPublicAcls       = optional(bool, true)
    IgnorePublicAcls      = optional(bool, true)
    BlockPublicPolicy     = optional(bool, true)
    RestrictPublicBuckets = optional(bool, true)
  })
  description = "Configuration block for the bucket public access settings. Omit or set to null to disable."
  default     = {}
}


variable "name" {
  type        = string
  description = "The name of the codebuild project"
}

variable "description" {
  type        = string
  description = "The description of the codebuild project"
}

variable "s3_artifact_arn"{
  type = string
  description = "The S3 artifact ARN"
}

variable "ecr_arn"{
  type = string
  description = "The Ecr ARN"
}

variable "source_config" {
  type = object({
    type      = string
    location  = optional(string)
    buildspec = optional(string)

    git_clone_depth      = optional(number)
    git_fetch_submodules = optional(bool)
    insecure_ssl         = optional(bool)

    report_build_status = optional(bool)
    build_status_config = optional(object({
      context    = string
      target_url = string
    }))
  })

  validation {
    condition = (
      var.source_config.build_status_config == null ||
      coalesce(var.source_config.report_build_status, false)
    )
    error_message = "build_status_config requires report_build_status = true."
  }
}

variable "environment" {
  type = object({
    type            = string
    image           = string
    compute_type    = string
    privileged_mode = bool
  })
}
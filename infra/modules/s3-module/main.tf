resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
  tags   = { for tag in var.tags : tag.key => tag.value }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = var.bucket_public_access.BlockPublicAcls
  block_public_policy     = var.bucket_public_access.BlockPublicPolicy
  ignore_public_acls      = var.bucket_public_access.IgnorePublicAcls
  restrict_public_buckets = var.bucket_public_access.RestrictPublicBuckets
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = var.bucket_versioning_enabled ? "ENABLED" : "SUSPENDED"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "this" {
  bucket              = aws_s3_bucket.this.id
  object_lock_enabled = var.bucket_lock_configuration != null ? "Enabled" : "Disabled"
  rule {
    default_retention {
      mode = var.bucket_lock_configuration != null ? var.bucket_lock_configuration.mode : null
      days = var.bucket_lock_configuration != null ? var.bucket_lock_configuration.days : null
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    bucket_key_enabled = var.bucket_encryption.BucketKeyEnabled
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.bucket_encryption.ServerSideAlgorithm
      kms_master_key_id = var.bucket_encryption.SSEKmsKeyId
    }
  }
}


resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count  = length(var.bucket_lifecycle) > 0 ? 1 : 0
  bucket = aws_s3_bucket.this.id
  dynamic "rule" {
    for_each = var.bucket_lifecycle
    content {
      id     = rule.value.id
      status = rule.value.status

      dynamic "expiration" {
        for_each = rule.value.expiration != null ? [rule.value.expiration] : []
        content {
          days = expiration.value.days
        }
      }

      dynamic "noncurrent_version_expiration" {
        for_each = rule.value.noncurrent_expiration != null ? [rule.value.noncurrent_expiration] : []
        content {
          noncurrent_days = noncurrent_version_expiration.value.days
        }
      }

      dynamic "transition" {
        for_each = rule.value.transitions
        content {
          days          = transition.value.days
          storage_class = transition.value.storage_class
        }
      }

      dynamic "noncurrent_version_transition" {
        for_each = rule.value.noncurrent_transitions
        content {
          noncurrent_days = noncurrent_version_transition.value.days
          storage_class   = noncurrent_version_transition.value.storage_class
        }
      }

    }
  }
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}
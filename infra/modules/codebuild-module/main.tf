resource "aws_cloudwatch_log_group" "codebuild_logs" {
  name              = "code"
  retention_in_days = 1
}

data "aws_kms_alias" "s3" {
  name = "alias/aws/s3"
}

resource "aws_codebuild_report_group" "this" {
  name           = "my-pipeline-report-group"
  type           = "TEST" #CODE_COVERAGE
  delete_reports = true
  export_config {
    type = "S3"
    s3_destination {
      bucket = ""
      path = "unit-tests"
      packaging = "ZIP" #NONE
      encryption_disabled = false
      encryption_key = data.aws_kms_alias.s3.arn
    }
  }
}

data "aws_iam_policy_document" "service_role" {
  statement {
    sid = "Logs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    effect = "Allow"
    resources = [ "${aws_cloudwatch_log_group.codebuild_logs.arn}:*" ]
  }
  statement {
    sid = "Reports"
    actions   = ["codebuild:CreateReport", "codebuild:UpdateReport",
                 "codebuild:BatchPutTestCases", "codebuild:BatchPutCodeCoverages"]
    effect = "Allow"
    resources = [ aws_codebuild_report_group.this.arn ]
  }
  statement {
    sid = "PipelineArtifacts"
    actions = [ "s3:PutObject", "s3:GetObject" ]
    effect = "Allow"
    resources = ["${var.s3_artifact_arn}/*"]
  }
  statement {
    sid       = "PipelineArtifactsBucket"
    actions   = ["s3:GetBucketLocation"]
    resources = [var.s3_artifact_arn]
  }
  statement {
    sid = "ECR"
    actions   = ["ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload",
                 "ecr:UploadLayerPart", "ecr:CompleteLayerUpload", "ecr:PutImage",
                 "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]
    effect = "Allow"
    resources = [ var.ecr_arn ]
  }
  statement {
    sid = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    effect = "Allow"
    resources = [ "*" ]# this action doesn't support resource level scoping
  }
}

resource "aws_codebuild_project" "this" {
  name         = var.name
  description  = var.description
  service_role = ""

  artifacts {
    type = "CODEPIPELINE"
  }

  logs_config {
    cloudwatch_logs {
      group_name = aws_cloudwatch_log_group.codebuild_logs.name
      status     = "ENABLED"
    }
  }
  #This block defines how codebuild will get commit from a source
  source {
    type                = var.source_config.type
    location            = var.source_config.location # null → omitted
    buildspec           = var.source_config.buildspec
    git_clone_depth     = var.source_config.git_clone_depth
    insecure_ssl        = var.source_config.insecure_ssl
    report_build_status = var.source_config.report_build_status

    dynamic "git_submodules_config" {
      for_each = var.source_config.git_fetch_submodules != null ? [1] : []
      content {
        fetch_submodules = var.source_config.git_fetch_submodules
      }
    }

    dynamic "build_status_config" {
      for_each = var.source_config.build_status_config != null ? [var.source_config.build_status_config] : []
      content {
        context    = build_status_config.value.context
        target_url = build_status_config.value.target_url
      }
    }
  }


  environment {
    type            = var.environment.type
    image           = var.environment.image
    compute_type    = var.environment.compute_type
    privileged_mode = var.environment.priviledged_mode
  }
}
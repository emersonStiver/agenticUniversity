module "s3" {
  source = "../s3-module"
  bucket_name = "artifact-store"
  tags = {
    Name        = "artifact-store"
    Environment = "dev"
  }
  bucket_versioning_enabled = true
}

resource "aws_codeconnections_connection" "github" {
  name = "github-connection"
  provider_type = "GitHub"
}

resource "aws_cloudwatch_log_group" "codebuild-logs" {
  name = "/aws/codebuild/app-build"
  retention_in_days = 14
}

resource "aws_iam_role" "codebuild_role" {
  name = "codebuild-role"
  description = "IAM role for CodeBuild project"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "codebuild.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

data "aws_iam_policy_document" "codebuild_permissions" {
  statement {
    sid = "Logs"
    effect = "Allow"
    actions = [ "logs:CreateLogStream", "logs:PutLogEvents" ]
    resources = [ "${aws_cloudwatch_log_group.codebuild-logs.arn}:*" ]
  }
  statement {
    sid = "ErcAuth"
    effect = "Allow"
    actions = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }
  statement {
    sid = "S3ArtifactoStoreAccess"
    effect = "Allow"
    actions = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"]
  }
  statement {
    sid = "EcrPush"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    resources = [ var.ecr_arn ]
  }
}
data "aws_iam_policy_document" "codebuild_assume_role_policy" {
  statement {
    sid = "AssumeRolePolicy"
    effect = "Allow"
    actions = [ "sts:AssumeRole" ]
    principals {
      type = "Service"
      identifiers = [ "codebuild.amazonaws.com" ]
    }
  }
}

resource "aws_iam_role" "codebuild_service_role" {
  name = "codebuild-service-role"
  assume_role_policy = data.aws_iam_policy_document.codebuild_assume_role_policy.json
}

resource "aws_iam_role_policy" "inline-policy" {
  role = aws_iam_role.codebuild_service_role.id
  policy = 
}


resource "aws_codebuild_project" "build" {
  name = "app-build"
  description = "Builds the application code"
  service_role = aws_iam_role.codebuild_service_role.arn
  
  source {
    type = "CodePipeline"
    buildspec = "buildspec.yml"
  }
  artifacts {
    type = "CodePipeline"
  }
  environment {
    type = "LINUX_CONTAINER"
    image = "aws/codebuild/amazonlinux-x86_64-standard:6.0"
    compute_type = "BUILD_GENERAL1_SMALL"
  }
}

resource "aws_codepipeline" "app" { 
  name = var.pipeline_name
  execution_mode = "Superseded"
  role_arn = ""

  artifact_store {
    type = "S3"
    location = module.s3.bucket_id
  }

  trigger {
    provider_type = "CodeStarSourceConnection"
    git_configuration {
      source_action_name = "Source"
      push {
        branches {
          includes = [ "main" ]
        }
      } 
    }
  }

  stage {
    name = "Source"
    action {
      name = "Source"
      owner = "AWS"
      category = "Source"
      provider = "CodeStarSourceConnection"
      version = "1"
      output_artifacts = ["SourceOutput"]

      configuration = {
        ConnectionArn = aws_codeconnections_connection.github.arn
        FullRepositoryId = "agentic-university"
        BranchName = "main"
      }
    }
  }

  stage {
    name = "Build"
    action {
      name = "Build"
      owner = "AWS"
      category = "Build"
      provider = "CodeBuild"
      version = "1"
      input_artifacts = ["SourceOutput"]
      output_artifacts = ["BuildOutput"]
      configuration = {
        ProjectName = aws_codebuild_project.build.name
      }
    }
  }
  
}
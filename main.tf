# Caterpillar Stream - Serverless Short Video Platform
# AWS Free Tier optimized infrastructure

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.4"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "caterpillar-stream"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

locals {
  app_name = "caterpillar-stream"
  suffix   = random_string.suffix.result

  # Bucket names (must be globally unique)
  video_bucket_name   = "${local.app_name}-videos-${local.suffix}"
  website_bucket_name = "${local.app_name}-website-${local.suffix}"

  # Lambda configuration
  lambda_runtime = "python3.11"
  lambda_timeout = 30
  lambda_memory  = 128  # Minimum for cost optimization

  # Video constraints
  max_file_size_mb = 50
  max_file_size_bytes = local.max_file_size_mb * 1024 * 1024
  allowed_video_types = ["video/mp4", "video/webm", "video/quicktime"]
}
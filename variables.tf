variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "enable_lifecycle_rules" {
  description = "Enable S3 lifecycle rules for video cleanup"
  type        = bool
  default     = false
}

variable "video_retention_days" {
  description = "Days to retain videos before automatic deletion (if lifecycle enabled)"
  type        = number
  default     = 30
}
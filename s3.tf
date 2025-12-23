# S3 Bucket for Video Storage
# Private bucket with Bucket Owner Enforced ownership and blocked public access

resource "aws_s3_bucket" "videos" {
  bucket = local.video_bucket_name

  tags = {
    Name = "Caterpillar Stream Videos"
    Type = "private-storage"
  }
}

# Bucket Owner Enforced (ACLs disabled) - as required
resource "aws_s3_bucket_ownership_controls" "videos" {
  bucket = aws_s3_bucket.videos.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Block ALL public access - security requirement
resource "aws_s3_bucket_public_access_block" "videos" {
  bucket = aws_s3_bucket.videos.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Versioning disabled to reduce costs
resource "aws_s3_bucket_versioning" "videos" {
  bucket = aws_s3_bucket.videos.id
  versioning_configuration {
    status = "Disabled"
  }
}

# Server-side encryption with AES256 (free)
resource "aws_s3_bucket_server_side_encryption_configuration" "videos" {
  bucket = aws_s3_bucket.videos.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# Optional lifecycle rule for automatic cleanup
resource "aws_s3_bucket_lifecycle_configuration" "videos" {
  count  = var.enable_lifecycle_rules ? 1 : 0
  bucket = aws_s3_bucket.videos.id

  rule {
    id     = "delete_old_videos"
    status = "Enabled"

    expiration {
      days = var.video_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 1
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

# CORS configuration for pre-signed URL uploads from the website
resource "aws_s3_bucket_cors_configuration" "videos" {
  bucket = aws_s3_bucket.videos.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["PUT", "GET", "HEAD"]
    allowed_origins = [
      "http://${aws_s3_bucket_website_configuration.website.website_endpoint}",
      "https://${aws_s3_bucket_website_configuration.website.website_endpoint}"
    ]
    expose_headers  = ["ETag"]
    max_age_seconds = 3600
  }
}

# S3 Bucket for Static Website Hosting
resource "aws_s3_bucket" "website" {
  bucket = local.website_bucket_name

  tags = {
    Name = "Caterpillar Stream Website"
    Type = "static-website"
  }
}

# Website configuration
resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# Website bucket needs to be public for static hosting
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.website]
}

# Website bucket ownership (ACLs disabled for consistency)
resource "aws_s3_bucket_ownership_controls" "website" {
  bucket = aws_s3_bucket.website.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}
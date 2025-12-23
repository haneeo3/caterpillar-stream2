# IAM Roles and Policies with Least Privilege
# Each Lambda function has its own role with minimal required permissions

# IAM role for upload URL Lambda function
resource "aws_iam_role" "lambda_upload_url" {
  name = "${local.app_name}-lambda-upload-url-${local.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "Lambda Upload URL Role"
  }
}

# IAM role for list videos Lambda function
resource "aws_iam_role" "lambda_list_videos" {
  name = "${local.app_name}-lambda-list-videos-${local.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "Lambda List Videos Role"
  }
}

# IAM role for delete video Lambda function
resource "aws_iam_role" "lambda_delete_video" {
  name = "${local.app_name}-lambda-delete-video-${local.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "Lambda Delete Video Role"
  }
}

# Basic execution role for all Lambda functions (CloudWatch Logs)
resource "aws_iam_role_policy_attachment" "lambda_upload_url_basic" {
  role       = aws_iam_role.lambda_upload_url.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_list_videos_basic" {
  role       = aws_iam_role.lambda_list_videos.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_delete_video_basic" {
  role       = aws_iam_role.lambda_delete_video.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Custom policy for upload URL function - can only generate presigned URLs
resource "aws_iam_role_policy" "lambda_upload_url_s3" {
  name = "${local.app_name}-lambda-upload-url-s3-${local.suffix}"
  role = aws_iam_role.lambda_upload_url.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          # Only the minimal permissions needed to generate presigned URLs
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Resource = "${aws_s3_bucket.videos.arn}/videos/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

# Custom policy for list videos function - can only list and read video objects
resource "aws_iam_role_policy" "lambda_list_videos_s3" {
  name = "${local.app_name}-lambda-list-videos-s3-${local.suffix}"
  role = aws_iam_role.lambda_list_videos.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.videos.arn
        Condition = {
          StringLike = {
            "s3:prefix" = ["videos/*"]
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectAttributes"
        ]
        Resource = "${aws_s3_bucket.videos.arn}/videos/*"
      }
    ]
  })
}

# Custom policy for delete video function - can only delete video objects
resource "aws_iam_role_policy" "lambda_delete_video_s3" {
  name = "${local.app_name}-lambda-delete-video-s3-${local.suffix}"
  role = aws_iam_role.lambda_delete_video.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",  # Needed to check if object exists
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.videos.arn}/videos/*"
      }
    ]
  })
}
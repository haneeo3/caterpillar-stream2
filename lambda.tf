# Lambda Functions for Caterpillar Stream
# All functions are stateless, low-memory, and scoped with least privilege IAM

# Package Lambda functions
data "archive_file" "upload_url" {
  type        = "zip"
  source_file = "${path.module}/lambda/src/upload_url.py"
  output_path = "${path.module}/lambda/packages/upload_url.zip"
}

data "archive_file" "list_videos" {
  type        = "zip"
  source_file = "${path.module}/lambda/src/list_videos.py"
  output_path = "${path.module}/lambda/packages/list_videos.zip"
}

data "archive_file" "delete_video" {
  type        = "zip"
  source_file = "${path.module}/lambda/src/delete_video.py"
  output_path = "${path.module}/lambda/packages/delete_video.zip"
}

# Lambda function to generate pre-signed upload URLs
resource "aws_lambda_function" "upload_url" {
  filename         = data.archive_file.upload_url.output_path
  function_name    = "${local.app_name}-upload-url-${local.suffix}"
  role            = aws_iam_role.lambda_upload_url.arn
  handler         = "upload_url.lambda_handler"
  source_code_hash = data.archive_file.upload_url.output_base64sha256
  runtime         = local.lambda_runtime
  timeout         = local.lambda_timeout
  memory_size     = local.lambda_memory

  environment {
    variables = {
      VIDEO_BUCKET_NAME     = aws_s3_bucket.videos.id
      MAX_FILE_SIZE_BYTES   = local.max_file_size_bytes
      ALLOWED_VIDEO_TYPES   = join(",", local.allowed_video_types)
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_upload_url_basic,
    aws_cloudwatch_log_group.upload_url,
  ]

  tags = {
    Name = "Upload URL Generator"
  }
}

# Lambda function to list videos
resource "aws_lambda_function" "list_videos" {
  filename         = data.archive_file.list_videos.output_path
  function_name    = "${local.app_name}-list-videos-${local.suffix}"
  role            = aws_iam_role.lambda_list_videos.arn
  handler         = "list_videos.lambda_handler"
  source_code_hash = data.archive_file.list_videos.output_base64sha256
  runtime         = local.lambda_runtime
  timeout         = local.lambda_timeout
  memory_size     = local.lambda_memory

  environment {
    variables = {
      VIDEO_BUCKET_NAME = aws_s3_bucket.videos.id
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_list_videos_basic,
    aws_cloudwatch_log_group.list_videos,
  ]

  tags = {
    Name = "Video List"
  }
}

# Lambda function to delete videos
resource "aws_lambda_function" "delete_video" {
  filename         = data.archive_file.delete_video.output_path
  function_name    = "${local.app_name}-delete-video-${local.suffix}"
  role            = aws_iam_role.lambda_delete_video.arn
  handler         = "delete_video.lambda_handler"
  source_code_hash = data.archive_file.delete_video.output_base64sha256
  runtime         = local.lambda_runtime
  timeout         = local.lambda_timeout
  memory_size     = local.lambda_memory

  environment {
    variables = {
      VIDEO_BUCKET_NAME = aws_s3_bucket.videos.id
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_delete_video_basic,
    aws_cloudwatch_log_group.delete_video,
  ]

  tags = {
    Name = "Video Delete"
  }
}

# CloudWatch Log Groups (explicit creation for better control)
resource "aws_cloudwatch_log_group" "upload_url" {
  name              = "/aws/lambda/${local.app_name}-upload-url-${local.suffix}"
  retention_in_days = 14  # Free tier friendly
}

resource "aws_cloudwatch_log_group" "list_videos" {
  name              = "/aws/lambda/${local.app_name}-list-videos-${local.suffix}"
  retention_in_days = 14  # Free tier friendly
}

resource "aws_cloudwatch_log_group" "delete_video" {
  name              = "/aws/lambda/${local.app_name}-delete-video-${local.suffix}"
  retention_in_days = 14  # Free tier friendly
}

# Lambda permissions for API Gateway integration
resource "aws_lambda_permission" "upload_url_api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.upload_url.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "list_videos_api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.list_videos.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "delete_video_api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delete_video.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}
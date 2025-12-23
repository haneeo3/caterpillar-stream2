# API Gateway HTTP API Configuration
# Using HTTP API instead of REST API for lower cost and better Free Tier compatibility

resource "aws_apigatewayv2_api" "main" {
  name          = "${local.app_name}-api-${local.suffix}"
  protocol_type = "HTTP"
  description   = "Caterpillar Stream API - Serverless video platform"

  cors_configuration {
    allow_credentials = false
    allow_headers     = ["content-type", "x-amz-date", "authorization", "x-api-key"]
    allow_methods     = ["*"]
    allow_origins     = [
      "http://${aws_s3_bucket_website_configuration.website.website_endpoint}",
      "https://${aws_s3_bucket_website_configuration.website.website_endpoint}"
    ]
    expose_headers    = ["date", "keep-alive"]
    max_age          = 86400
  }

  tags = {
    Name = "Caterpillar Stream API"
  }
}

# API Gateway Stage (required for HTTP API)
resource "aws_apigatewayv2_stage" "main" {
  api_id      = aws_apigatewayv2_api.main.id
  name        = "v1"
  auto_deploy = true

  throttle_settings {
    burst_limit = 100   # Free Tier friendly limits
    rate_limit  = 50
  }

  default_route_settings {
    throttling_burst_limit = 100
    throttling_rate_limit  = 50
  }

  tags = {
    Name = "API Main Stage"
  }
}

# Lambda Integrations
resource "aws_apigatewayv2_integration" "upload_url" {
  api_id = aws_apigatewayv2_api.main.id

  integration_uri    = aws_lambda_function.upload_url.invoke_arn
  integration_type   = "AWS_PROXY"
  integration_method = "POST"

  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_integration" "list_videos" {
  api_id = aws_apigatewayv2_api.main.id

  integration_uri    = aws_lambda_function.list_videos.invoke_arn
  integration_type   = "AWS_PROXY"
  integration_method = "POST"

  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_integration" "delete_video" {
  api_id = aws_apigatewayv2_api.main.id

  integration_uri    = aws_lambda_function.delete_video.invoke_arn
  integration_type   = "AWS_PROXY"
  integration_method = "POST"

  payload_format_version = "2.0"
}

# Routes
resource "aws_apigatewayv2_route" "upload_url" {
  api_id = aws_apigatewayv2_api.main.id

  route_key = "POST /upload-url"
  target    = "integrations/${aws_apigatewayv2_integration.upload_url.id}"
}

resource "aws_apigatewayv2_route" "list_videos" {
  api_id = aws_apigatewayv2_api.main.id

  route_key = "GET /videos"
  target    = "integrations/${aws_apigatewayv2_integration.list_videos.id}"
}

resource "aws_apigatewayv2_route" "delete_video" {
  api_id = aws_apigatewayv2_api.main.id

  route_key = "DELETE /video/{id+}"
  target    = "integrations/${aws_apigatewayv2_integration.delete_video.id}"
}

# OPTIONS routes for CORS preflight (HTTP API handles this automatically, but explicit for clarity)
resource "aws_apigatewayv2_route" "options_upload_url" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "OPTIONS /upload-url"
  target    = "integrations/${aws_apigatewayv2_integration.upload_url.id}"
}

resource "aws_apigatewayv2_route" "options_videos" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "OPTIONS /videos"
  target    = "integrations/${aws_apigatewayv2_integration.list_videos.id}"
}

resource "aws_apigatewayv2_route" "options_delete_video" {
  api_id = aws_apigatewayv2_api.main.id
  route_key = "OPTIONS /video/{id+}"
  target    = "integrations/${aws_apigatewayv2_integration.delete_video.id}"
}
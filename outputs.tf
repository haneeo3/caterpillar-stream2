output "website_url" {
  description = "URL of the static website"
  value       = "http://${aws_s3_bucket_website_configuration.website.website_endpoint}"
}

output "api_gateway_url" {
  description = "API Gateway HTTP API base URL"
  value       = aws_apigatewayv2_api.main.api_endpoint
}

output "video_bucket_name" {
  description = "Name of the S3 bucket storing videos"
  value       = aws_s3_bucket.videos.id
}

output "website_bucket_name" {
  description = "Name of the S3 bucket hosting the website"
  value       = aws_s3_bucket.website.id
}

output "lambda_functions" {
  description = "Lambda function names"
  value = {
    upload_url = aws_lambda_function.upload_url.function_name
    list_videos = aws_lambda_function.list_videos.function_name
    delete_video = aws_lambda_function.delete_video.function_name
  }
}
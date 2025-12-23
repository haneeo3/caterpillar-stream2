# Website deployment to S3
# Uploads static files and configures API URL

# Local file that will have API URL injected
resource "local_file" "app_js_configured" {
  content = replace(
    file("${path.module}/website/app.js"),
    "API_GATEWAY_URL_PLACEHOLDER",
    "${aws_apigatewayv2_api.main.api_endpoint}/v1"
  )
  filename = "${path.module}/website/app_configured.js"

  depends_on = [aws_apigatewayv2_api.main, aws_apigatewayv2_stage.main]
}

# Upload website files to S3
resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.website.id
  key          = "index.html"
  source       = "${path.module}/website/index.html"
  etag         = filemd5("${path.module}/website/index.html")
  content_type = "text/html"
}

resource "aws_s3_object" "style_css" {
  bucket       = aws_s3_bucket.website.id
  key          = "style.css"
  source       = "${path.module}/website/style.css"
  etag         = filemd5("${path.module}/website/style.css")
  content_type = "text/css"
}

resource "aws_s3_object" "app_js" {
  bucket       = aws_s3_bucket.website.id
  key          = "app.js"
  source       = local_file.app_js_configured.filename
  etag         = local_file.app_js_configured.content_md5
  content_type = "application/javascript"

  depends_on = [local_file.app_js_configured]
}

resource "aws_s3_object" "error_html" {
  bucket       = aws_s3_bucket.website.id
  key          = "error.html"
  source       = "${path.module}/website/error.html"
  etag         = filemd5("${path.module}/website/error.html")
  content_type = "text/html"
}
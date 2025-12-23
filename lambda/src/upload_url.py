"""
Lambda function to generate pre-signed URLs for video uploads.
Enforces file size and MIME type restrictions for security.
"""
import json
import boto3
import uuid
import os
from datetime import datetime
from botocore.exceptions import ClientError

s3_client = boto3.client('s3')

# Configuration from environment variables
BUCKET_NAME = os.environ['VIDEO_BUCKET_NAME']
MAX_FILE_SIZE = int(os.environ.get('MAX_FILE_SIZE_BYTES', '52428800'))  # 50MB default
ALLOWED_CONTENT_TYPES = os.environ.get('ALLOWED_VIDEO_TYPES', 'video/mp4,video/webm,video/quicktime').split(',')
PRESIGNED_URL_EXPIRATION = 300  # 5 minutes

def lambda_handler(event, context):
    """Generate pre-signed URL for video upload."""
    try:
        # Parse request body
        if event.get('body'):
            try:
                body = json.loads(event['body'])
            except json.JSONDecodeError:
                return {
                    'statusCode': 400,
                    'headers': {
                        'Content-Type': 'application/json',
                        'Access-Control-Allow-Origin': '*',
                        'Access-Control-Allow-Methods': 'POST, OPTIONS',
                        'Access-Control-Allow-Headers': 'Content-Type'
                    },
                    'body': json.dumps({'error': 'Invalid JSON in request body'})
                }
        else:
            body = {}

        # Extract and validate parameters
        filename = body.get('filename', f'video-{uuid.uuid4()}.mp4')
        content_type = body.get('contentType', 'video/mp4')
        file_size = body.get('fileSize', 0)

        # Validate content type
        if content_type not in ALLOWED_CONTENT_TYPES:
            return {
                'statusCode': 400,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'error': f'Content type {content_type} not allowed. Allowed types: {", ".join(ALLOWED_CONTENT_TYPES)}'
                })
            }

        # Validate file size
        if file_size > MAX_FILE_SIZE:
            return {
                'statusCode': 400,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'error': f'File size {file_size} bytes exceeds maximum allowed size of {MAX_FILE_SIZE} bytes'
                })
            }

        # Generate unique S3 key with timestamp
        timestamp = datetime.utcnow().strftime('%Y%m%d-%H%M%S')
        file_extension = filename.split('.')[-1] if '.' in filename else 'mp4'
        s3_key = f"videos/{timestamp}-{uuid.uuid4().hex[:8]}.{file_extension}"

        # Generate pre-signed URL with conditions
        try:
            presigned_url = s3_client.generate_presigned_url(
                'put_object',
                Params={
                    'Bucket': BUCKET_NAME,
                    'Key': s3_key,
                    'ContentType': content_type,
                    'Metadata': {
                        'original-filename': filename,
                        'upload-timestamp': timestamp,
                        'content-type': content_type
                    }
                },
                ExpiresIn=PRESIGNED_URL_EXPIRATION,
                HttpMethod='PUT'
            )

            return {
                'statusCode': 200,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'uploadUrl': presigned_url,
                    'videoId': s3_key,
                    'expiresIn': PRESIGNED_URL_EXPIRATION,
                    'maxFileSize': MAX_FILE_SIZE,
                    'allowedTypes': ALLOWED_CONTENT_TYPES
                })
            }

        except ClientError as e:
            print(f"Error generating presigned URL: {str(e)}")
            return {
                'statusCode': 500,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({'error': 'Failed to generate upload URL'})
            }

    except Exception as e:
        print(f"Unexpected error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'POST, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({'error': 'Internal server error'})
        }
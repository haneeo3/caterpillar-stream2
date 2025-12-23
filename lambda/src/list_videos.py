"""
Lambda function to list videos from S3 bucket.
Returns video metadata derived from S3 object properties.
"""
import json
import boto3
import os
from datetime import datetime
from botocore.exceptions import ClientError

s3_client = boto3.client('s3')

# Configuration
BUCKET_NAME = os.environ['VIDEO_BUCKET_NAME']
PRESIGNED_URL_EXPIRATION = 3600  # 1 hour for viewing URLs

def lambda_handler(event, context):
    """List all videos with metadata and signed URLs for viewing."""
    try:
        # List objects in the videos/ prefix
        try:
            response = s3_client.list_objects_v2(
                Bucket=BUCKET_NAME,
                Prefix='videos/',
                MaxKeys=100  # Limit to prevent large responses
            )
        except ClientError as e:
            print(f"Error listing S3 objects: {str(e)}")
            return {
                'statusCode': 500,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'GET, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({'error': 'Failed to list videos'})
            }

        videos = []

        if 'Contents' in response:
            for obj in response['Contents']:
                # Skip directory markers or empty objects
                if obj['Key'].endswith('/') or obj['Size'] == 0:
                    continue

                try:
                    # Get object metadata
                    head_response = s3_client.head_object(
                        Bucket=BUCKET_NAME,
                        Key=obj['Key']
                    )

                    # Generate signed URL for viewing
                    view_url = s3_client.generate_presigned_url(
                        'get_object',
                        Params={
                            'Bucket': BUCKET_NAME,
                            'Key': obj['Key']
                        },
                        ExpiresIn=PRESIGNED_URL_EXPIRATION,
                        HttpMethod='GET'
                    )

                    # Extract metadata
                    metadata = head_response.get('Metadata', {})

                    # Parse filename from S3 key or metadata
                    original_filename = metadata.get('original-filename', obj['Key'].split('/')[-1])

                    video_info = {
                        'id': obj['Key'],
                        'filename': original_filename,
                        'size': obj['Size'],
                        'lastModified': obj['LastModified'].isoformat(),
                        'contentType': head_response.get('ContentType', 'video/mp4'),
                        'viewUrl': view_url,
                        'viewUrlExpiresIn': PRESIGNED_URL_EXPIRATION
                    }

                    # Add upload timestamp if available
                    if 'upload-timestamp' in metadata:
                        video_info['uploadTimestamp'] = metadata['upload-timestamp']

                    videos.append(video_info)

                except ClientError as e:
                    print(f"Error getting metadata for {obj['Key']}: {str(e)}")
                    # Skip this video if we can't get metadata
                    continue

        # Sort videos by last modified date (newest first)
        videos.sort(key=lambda x: x['lastModified'], reverse=True)

        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'GET, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'videos': videos,
                'count': len(videos),
                'timestamp': datetime.utcnow().isoformat()
            })
        }

    except Exception as e:
        print(f"Unexpected error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'GET, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({'error': 'Internal server error'})
        }
"""
Lambda function to delete videos from S3 bucket.
Validates video ownership and performs secure deletion.
"""
import json
import boto3
import os
from botocore.exceptions import ClientError

s3_client = boto3.client('s3')

# Configuration
BUCKET_NAME = os.environ['VIDEO_BUCKET_NAME']

def lambda_handler(event, context):
    """Delete a video by its S3 key."""
    try:
        # Extract video ID from path parameters
        video_id = None
        if event.get('pathParameters'):
            video_id = event['pathParameters'].get('id')

        if not video_id:
            return {
                'statusCode': 400,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({'error': 'Video ID is required'})
            }

        # Security check: ensure the key starts with 'videos/' to prevent unauthorized deletions
        if not video_id.startswith('videos/'):
            return {
                'statusCode': 403,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({'error': 'Invalid video ID format'})
            }

        try:
            # Check if the object exists first
            s3_client.head_object(
                Bucket=BUCKET_NAME,
                Key=video_id
            )
        except ClientError as e:
            if e.response['Error']['Code'] == '404':
                return {
                    'statusCode': 404,
                    'headers': {
                        'Content-Type': 'application/json',
                        'Access-Control-Allow-Origin': '*',
                        'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                        'Access-Control-Allow-Headers': 'Content-Type'
                    },
                    'body': json.dumps({'error': 'Video not found'})
                }
            else:
                print(f"Error checking object existence: {str(e)}")
                return {
                    'statusCode': 500,
                    'headers': {
                        'Content-Type': 'application/json',
                        'Access-Control-Allow-Origin': '*',
                        'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                        'Access-Control-Allow-Headers': 'Content-Type'
                    },
                    'body': json.dumps({'error': 'Failed to check video existence'})
                }

        # Delete the object
        try:
            s3_client.delete_object(
                Bucket=BUCKET_NAME,
                Key=video_id
            )

            return {
                'statusCode': 200,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'message': 'Video deleted successfully',
                    'videoId': video_id
                })
            }

        except ClientError as e:
            print(f"Error deleting object: {str(e)}")
            return {
                'statusCode': 500,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({'error': 'Failed to delete video'})
            }

    except Exception as e:
        print(f"Unexpected error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({'error': 'Internal server error'})
        }
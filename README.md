# 🐛 Caterpillar Stream - Serverless Short Video Platform

A fully serverless, AWS Free Tier-friendly short video streaming platform built with modern cloud architecture principles.

## 🏗️ Architecture Overview

Caterpillar Stream uses a completely serverless architecture optimized for cost, simplicity, and security:

### Core Components

1. **S3 Static Website Hosting** - Simple, cost-effective frontend hosting
2. **API Gateway HTTP API** - Cost-optimized API layer (vs REST API)
3. **AWS Lambda Functions** - Serverless compute with minimal memory footprint
4. **S3 Private Bucket** - Secure video storage with presigned URLs
5. **IAM Least Privilege** - Security-first access controls

### Key Design Decisions

#### **Why Pre-signed URLs?**
- **Security**: S3 bucket remains private, no public access
- **Simplicity**: No complex upload handling in Lambda
- **Performance**: Direct client-to-S3 upload, reducing Lambda execution time
- **Cost**: Minimal Lambda usage for upload operations

#### **Why HTTP API vs REST API?**
- **Cost**: Up to 70% cheaper than REST API
- **Performance**: Lower latency
- **Simplicity**: Built-in CORS, automatic deployments
- **Free Tier Friendly**: Better request limits

#### **Why No Database?**
- **Cost**: Eliminates DynamoDB charges
- **Simplicity**: S3 object metadata provides sufficient information
- **Scalability**: S3 handles billions of objects natively
- **Free Tier**: No database instance costs

#### **Why S3 Static Website vs CloudFront?**
- **Simplicity**: Zero configuration complexity
- **Cost**: No CloudFront distribution charges
- **Free Tier**: S3 website hosting is free
- **Upgradeable**: CloudFront can be added later without code changes

## 📋 Features

- **Video Upload**: Secure presigned URL uploads with validation
- **Video Streaming**: Signed URLs for private video access
- **Video Management**: List and delete videos
- **Security**: Private S3 bucket, IAM least privilege, CORS protection
- **Responsive**: Mobile-friendly interface
- **Real-time**: Live upload progress and status updates

## 🔧 Technical Specifications

### Infrastructure
- **Compute**: AWS Lambda (Python 3.11, 128MB memory)
- **Storage**: S3 with AES-256 encryption
- **API**: API Gateway HTTP API with throttling
- **Security**: IAM roles per function, no wildcard permissions
- **Monitoring**: CloudWatch Logs (14-day retention)

### Constraints
- **Video Size**: 50MB maximum per video
- **Video Length**: ≤60 seconds (enforced by client)
- **Formats**: MP4, WebM, QuickTime
- **Retention**: Optional lifecycle rules for cleanup

### Free Tier Usage
- **Lambda**: 1M requests, 400K GB-seconds per month
- **S3**: 5GB storage, 20K GET/PUT requests
- **API Gateway**: 1M HTTP API requests
- **CloudWatch**: 5GB logs, 10 custom metrics

## 🚀 Deployment

### Prerequisites
- AWS CLI configured
- Terraform >= 1.0 installed
- Valid AWS credentials with appropriate permissions

### Quick Start

1. **Clone and Initialize**
   ```bash
   git clone <repository>
   cd caterpillar-stream
   terraform init
   ```

2. **Review Configuration**
   ```bash
   # Edit variables if needed
   vim terraform.tfvars
   ```

3. **Deploy Infrastructure**
   ```bash
   terraform plan
   terraform apply
   ```

4. **Get Website URL**
   ```bash
   terraform output website_url
   ```

### Configuration Options

```hcl
# terraform.tfvars
aws_region = "us-east-1"
environment = "prod"

# Optional: Enable automatic video cleanup
enable_lifecycle_rules = true
video_retention_days = 30
```

## 🔐 Security Features

### S3 Bucket Security
- **Bucket Owner Enforced** ownership (ACLs disabled)
- **Block all public access** enabled
- **Server-side encryption** with AES-256
- **CORS** configured for website domain only

### IAM Security
- **Separate roles** per Lambda function
- **Least privilege** permissions
- **No wildcard** permissions
- **Scoped resource access** (videos/* prefix only)

### API Security
- **Throttling** enabled (100 burst, 50 rate)
- **CORS** configured for website origin only
- **Input validation** in Lambda functions
- **Secure error handling** (no sensitive data exposure)

## 📊 Cost Optimization

### Free Tier Optimizations
- **Lambda**: 128MB memory (minimum)
- **S3**: Standard storage class
- **API Gateway**: HTTP API (cheapest option)
- **CloudWatch**: 14-day log retention

### Estimated Costs (Beyond Free Tier)
- **Lambda**: ~$0.0000002 per request
- **S3 Storage**: ~$0.023 per GB/month
- **API Gateway**: ~$1 per million requests
- **Data Transfer**: ~$0.09 per GB

## 🛠️ Development

### Local Testing
```bash
# Validate Terraform
terraform validate

# Format code
terraform fmt -recursive

# Check costs
terraform plan
```

### File Structure
```
caterpillar-stream/
├── main.tf              # Main configuration
├── variables.tf         # Input variables
├── outputs.tf           # Output values
├── s3.tf               # S3 bucket configurations
├── lambda.tf           # Lambda functions
├── iam.tf              # IAM roles and policies
├── api_gateway.tf      # API Gateway configuration
├── website.tf          # Website deployment
├── lambda/
│   ├── src/           # Lambda source code
│   └── packages/      # Deployment packages
└── website/           # Frontend files
```

## 🔄 Operational Tasks

### Monitoring
- **CloudWatch Logs**: Function logs available for 14 days
- **Metrics**: Built-in Lambda and API Gateway metrics
- **Alarms**: Can be added via Terraform for critical thresholds

### Backup & Recovery
- **Infrastructure**: Version controlled with Terraform
- **Videos**: Stored in S3 with optional versioning
- **Configuration**: All settings in Terraform state

### Scaling Considerations
- **Lambda**: Auto-scales to 1000 concurrent executions
- **S3**: Unlimited storage capacity
- **API Gateway**: 10K requests per second default
- **CloudFront**: Can be added for global distribution

## 🚨 Troubleshooting

### Common Issues

1. **CORS Errors**
   - Check S3 CORS configuration
   - Verify API Gateway CORS settings
   - Ensure website domain matches configuration

2. **Upload Failures**
   - Check file size limits (50MB max)
   - Verify content type restrictions
   - Review Lambda logs for errors

3. **Access Denied**
   - Verify IAM role permissions
   - Check S3 bucket policies
   - Ensure presigned URL hasn't expired

### Debugging
```bash
# View Lambda logs
aws logs describe-log-groups --log-group-name-prefix "/aws/lambda/caterpillar-stream"

# Test API endpoints
curl -X GET "$(terraform output -raw api_gateway_url)/videos"

# Check S3 bucket contents
aws s3 ls s3://$(terraform output -raw video_bucket_name)/videos/
```

## 📈 Future Enhancements

### Potential Additions (while maintaining Free Tier focus)
- **CloudFront CDN**: Global content delivery
- **Cognito Authentication**: User management
- **Step Functions**: Video processing workflows
- **EventBridge**: Event-driven architecture
- **Lambda Edge**: Edge computing for optimization

### Migration Paths
- **Database**: Easy migration to DynamoDB for complex metadata
- **Processing**: Add video transcoding with MediaConvert
- **Analytics**: Integration with CloudWatch Insights
- **Caching**: ElastiCache for frequently accessed data

## 📝 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📞 Support

For issues and questions:
- Check the troubleshooting section
- Review AWS documentation
- Create an issue in the repository
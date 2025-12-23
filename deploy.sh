#!/bin/bash
set -e

echo "🐛 Caterpillar Stream Deployment Script"
echo "======================================="

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform is not installed. Please install Terraform first."
    exit 1
fi

if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI is not installed. Please install AWS CLI first."
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS credentials not configured. Please run 'aws configure' first."
    exit 1
fi

echo "✅ Prerequisites satisfied"

# Create terraform.tfvars if it doesn't exist
if [ ! -f "terraform.tfvars" ]; then
    echo "📝 Creating terraform.tfvars from example..."
    cp terraform.tfvars.example terraform.tfvars
    echo "📝 Please review and customize terraform.tfvars before continuing"
    echo "Press Enter to continue..."
    read
fi

# Initialize Terraform
echo "🔧 Initializing Terraform..."
terraform init

# Validate configuration
echo "✅ Validating Terraform configuration..."
terraform validate

# Format code
echo "📐 Formatting Terraform code..."
terraform fmt -recursive

# Create deployment plan
echo "📋 Creating deployment plan..."
terraform plan -out=tfplan

# Ask for confirmation
echo ""
echo "🚀 Ready to deploy Caterpillar Stream!"
echo "This will create AWS resources that may incur charges."
echo "Review the plan above carefully."
echo ""
read -p "Do you want to proceed with deployment? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Deployment cancelled"
    exit 1
fi

# Apply the plan
echo "🚀 Deploying infrastructure..."
terraform apply tfplan

# Clean up plan file
rm -f tfplan

# Show outputs
echo ""
echo "🎉 Deployment completed successfully!"
echo "======================================"
terraform output

echo ""
echo "📋 Next Steps:"
echo "1. Visit the website URL shown above"
echo "2. Upload your first video"
echo "3. Test the video streaming functionality"
echo ""
echo "📚 For troubleshooting, see README.md"
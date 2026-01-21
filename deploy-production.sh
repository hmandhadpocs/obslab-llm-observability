#!/bin/bash
set -e

STACK_NAME="travel-advisor-production"
REGION="us-east-1"
TEMPLATE="cloudformation-production.yaml"

echo "=========================================================================================================="
echo "TRAVEL ADVISOR - PRODUCTION DEPLOYMENT"
echo "=========================================================================================================="
echo "Stack Name: $STACK_NAME"
echo "Region: $REGION"
echo "Template: $TEMPLATE"
echo ""
echo "This deployment includes all 4 critical fixes:"
echo "  Fix #1: Python packages installed for ec2-user with --user flag"
echo "  Fix #2: OneAgent URL uses /unix/default/latest"
echo "  Fix #3: File creation uses echo append instead of heredoc"
echo "  Fix #4: .env file without 'export' keyword (systemd EnvironmentFile compatibility)"
echo ""
echo "=========================================================================================================="
echo ""

# Check if stack already exists
if aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION > /dev/null 2>&1; then
  echo "⚠ Stack $STACK_NAME already exists!"
  echo "Delete it first with: aws cloudformation delete-stack --stack-name $STACK_NAME --region $REGION"
  exit 1
fi

# Prompt for parameters
echo "Please provide the following parameters:"
echo ""

read -p "S3 Bucket Name [travel-advisor-769137404290]: " S3_BUCKET
S3_BUCKET=${S3_BUCKET:-travel-advisor-769137404290}

read -p "Dynatrace Tenant (e.g., abc12345.live.dynatrace.com) [mqx80646.live.dynatrace.com]: " DT_TENANT
DT_TENANT=${DT_TENANT:-mqx80646.live.dynatrace.com}

read -sp "Dynatrace API Token (starts with dt0c01.): " DT_API_TOKEN
echo ""

read -sp "Dynatrace PaaS Token (starts with dt0c01.): " DT_PAAS_TOKEN
echo ""

read -p "Instance Type [t3.micro]: " INSTANCE_TYPE
INSTANCE_TYPE=${INSTANCE_TYPE:-t3.micro}

echo ""
echo "=========================================================================================================="
echo "DEPLOYMENT PARAMETERS"
echo "=========================================================================================================="
echo "S3 Bucket: $S3_BUCKET"
echo "Dynatrace Tenant: $DT_TENANT"
echo "API Token: ${DT_API_TOKEN:0:15}... (hidden)"
echo "PaaS Token: ${DT_PAAS_TOKEN:0:15}... (hidden)"
echo "Instance Type: $INSTANCE_TYPE"
echo "=========================================================================================================="
echo ""

read -p "Proceed with deployment? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
  echo "Deployment cancelled"
  exit 0
fi

echo ""
echo "Deploying CloudFormation stack..."

aws cloudformation create-stack \
  --stack-name $STACK_NAME \
  --template-body file://$TEMPLATE \
  --capabilities CAPABILITY_NAMED_IAM \
  --region $REGION \
  --parameters \
    ParameterKey=S3BucketName,ParameterValue=$S3_BUCKET \
    ParameterKey=DynatraceTenant,ParameterValue=$DT_TENANT \
    ParameterKey=DynatraceApiToken,ParameterValue=$DT_API_TOKEN \
    ParameterKey=DynatracePaasToken,ParameterValue=$DT_PAAS_TOKEN \
    ParameterKey=InstanceType,ParameterValue=$INSTANCE_TYPE

echo "✓ Stack creation initiated"
echo ""
echo "Waiting for stack to complete (this takes ~20 minutes)..."
echo ""
echo "Monitor progress:"
echo "  aws cloudformation describe-stack-events --stack-name $STACK_NAME --region $REGION --max-items 20"
echo ""
echo "Or wait for completion:"
echo "  aws cloudformation wait stack-create-complete --stack-name $STACK_NAME --region $REGION"
echo ""

# Wait for stack
aws cloudformation wait stack-create-complete --stack-name $STACK_NAME --region $REGION

echo ""
echo "=========================================================================================================="
echo "DEPLOYMENT COMPLETE!"
echo "=========================================================================================================="

# Get outputs
INSTANCE_ID=$(aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION --query 'Stacks[0].Outputs[?OutputKey==`InstanceId`].OutputValue' --output text)
PUBLIC_IP=$(aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION --query 'Stacks[0].Outputs[?OutputKey==`PublicIP`].OutputValue' --output text)
APP_URL=$(aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION --query 'Stacks[0].Outputs[?OutputKey==`ApplicationURL`].OutputValue' --output text)

echo "Instance ID: $INSTANCE_ID"
echo "Public IP: $PUBLIC_IP"
echo "App URL: $APP_URL"
echo ""
echo "Connect via SSM:"
echo "  aws ssm start-session --target $INSTANCE_ID --region $REGION"
echo ""
echo "View deployment logs:"
echo "  tail -f /var/log/user-data.log"
echo ""
echo "View app logs:"
echo "  tail -f /var/log/travel-advisor/app.log"
echo ""
echo "Test the app:"
echo "  curl $APP_URL"
echo ""
echo "Dynatrace Dashboard:"
echo "  https://$DT_TENANT/ui/apps/dynatrace.classic.services"
echo ""
echo "=========================================================================================================="

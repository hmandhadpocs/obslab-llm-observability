# Travel Advisor - Production Deployment Guide

## Overview

This guide covers deploying the Travel Advisor application to AWS EC2 using CloudFormation with full automation and all critical fixes applied.

## Prerequisites

1. **AWS Account** with appropriate permissions:
   - EC2, IAM, CloudFormation, S3, SSM, Systems Manager
   - Bedrock access (for AI model invocation)

2. **AWS CLI** configured with credentials:
   ```bash
   aws configure
   ```

3. **S3 Bucket** with `app.zip` uploaded:
   ```bash
   # Create bucket (if needed)
   aws s3 mb s3://your-bucket-name --region us-east-1
   
   # Upload application code
   zip -r app.zip . -x "*.git*" -x "*venv*" -x "*.DS_Store"
   aws s3 cp app.zip s3://your-bucket-name/
   ```

4. **Dynatrace Account** with:
   - API Token (for OTLP export)
   - PaaS Token (for OneAgent installation)

## Quick Start

### Option 1: Interactive Deployment (Recommended)

```bash
./deploy-production.sh
```

This script will prompt you for:
- S3 Bucket Name
- Dynatrace Tenant URL
- Dynatrace API Token
- Dynatrace PaaS Token
- EC2 Instance Type

### Option 2: Direct CloudFormation Deployment

```bash
aws cloudformation create-stack \
  --stack-name travel-advisor-production \
  --template-body file://cloudformation-production.yaml \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1 \
  --parameters \
    ParameterKey=S3BucketName,ParameterValue=your-bucket-name \
    ParameterKey=DynatraceTenant,ParameterValue=abc12345.live.dynatrace.com \
    ParameterKey=DynatraceApiToken,ParameterValue=dt0c01.YOUR_API_TOKEN \
    ParameterKey=DynatracePaasToken,ParameterValue=dt0c01.YOUR_PAAS_TOKEN \
    ParameterKey=InstanceType,ParameterValue=t3.micro
```

## Deployment Phases

The deployment executes 7 automated phases (~20 minutes total):

1. **Phase 1: Infrastructure Verification** (~1 min)
   - Validates S3 bucket access
   - Verifies app.zip exists
   - Checks SSM parameter access

2. **Phase 2: System Setup** (~3 min)
   - Updates system packages
   - Installs Python 3.9
   - Creates application directories

3. **Phase 3: Code Deployment** (~2 min)
   - Downloads app.zip from S3
   - Extracts to /opt/travel-advisor
   - Verifies critical files

4. **Phase 4: Python Dependencies** (~5 min)
   - Installs packages for ec2-user (Fix #1)
   - Fixes traceloop-sdk version
   - Verifies imports

5. **Phase 5: OneAgent Installation** (~4 min)
   - Downloads OneAgent (Fix #2: correct URL)
   - Installs and starts OneAgent
   - Verifies connection to Dynatrace

6. **Phase 6: App Configuration** (~1 min)
   - Creates .env file (Fix #3 & #4)
   - Configures systemd service
   - Sets permissions

7. **Phase 7: App Startup** (~2 min)
   - Starts application service
   - Verifies HTTP 200 response
   - Confirms OTLP trace export

## Critical Fixes Applied

### Fix #1: Python Package User Context
**Problem**: Packages installed as root, but app runs as ec2-user
**Solution**: Install packages with `--user` flag for ec2-user

### Fix #2: OneAgent URL Path
**Problem**: Wrong URL caused "cannot execute binary file" error
**Solution**: Use `/unix/default/latest` instead of `/unix/paas/latest`

### Fix #3: File Creation Syntax
**Problem**: Heredoc syntax fails in UserData
**Solution**: Use simple echo append commands

### Fix #4: Environment File Format
**Problem**: systemd EnvironmentFile doesn't support `export` keyword
**Solution**: Use plain `KEY=VALUE` format

## Monitoring Deployment

### View CloudFormation Events
```bash
aws cloudformation describe-stack-events \
  --stack-name travel-advisor-production \
  --region us-east-1 \
  --max-items 20
```

### Wait for Completion
```bash
aws cloudformation wait stack-create-complete \
  --stack-name travel-advisor-production \
  --region us-east-1
```

### Connect to Instance
```bash
# Get instance ID
INSTANCE_ID=$(aws cloudformation describe-stacks \
  --stack-name travel-advisor-production \
  --region us-east-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`InstanceId`].OutputValue' \
  --output text)

# Connect via SSM
aws ssm start-session --target $INSTANCE_ID --region us-east-1
```

### View Logs
```bash
# UserData deployment logs
tail -f /var/log/user-data.log

# Application logs
tail -f /var/log/travel-advisor/app.log

# Check service status
sudo systemctl status travel-advisor
sudo systemctl status oneagent
```

## Accessing the Application

### Get Application URL
```bash
aws cloudformation describe-stacks \
  --stack-name travel-advisor-production \
  --region us-east-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`ApplicationURL`].OutputValue' \
  --output text
```

### Test the Application
```bash
curl http://YOUR_PUBLIC_IP:8080/
```

### Open in Browser
Navigate to: `http://YOUR_PUBLIC_IP:8080`

## Dynatrace Integration

### View Traces
1. Open Dynatrace tenant: `https://YOUR_TENANT.live.dynatrace.com`
2. Navigate to: **Services** → **travel-advisor**
3. View distributed traces and metrics

### Verify OTLP Export
```bash
# Check app logs for OTLP export
grep "exporting" /var/log/travel-advisor/app.log
```

## Troubleshooting

### Deployment Failed
```bash
# Check CloudFormation events
aws cloudformation describe-stack-events \
  --stack-name travel-advisor-production \
  --region us-east-1 \
  --query 'StackEvents[?ResourceStatus==`CREATE_FAILED`]'

# View UserData logs
aws ssm start-session --target INSTANCE_ID --region us-east-1
tail -100 /var/log/user-data.log
```

### Application Not Responding
```bash
# Check service status
sudo systemctl status travel-advisor

# View app logs
tail -50 /var/log/travel-advisor/app.log

# Restart service
sudo systemctl restart travel-advisor
```

### OneAgent Not Connected
```bash
# Check OneAgent status
sudo systemctl status oneagent

# View OneAgent logs
sudo cat /tmp/oneagent-install.log
```

## Cleanup

### Delete Stack
```bash
aws cloudformation delete-stack \
  --stack-name travel-advisor-production \
  --region us-east-1

# Wait for deletion
aws cloudformation wait stack-delete-complete \
  --stack-name travel-advisor-production \
  --region us-east-1
```

### Delete SSM Parameters
```bash
aws ssm delete-parameter \
  --name /travel-advisor/travel-advisor-production/dynatrace/api-token \
  --region us-east-1

aws ssm delete-parameter \
  --name /travel-advisor/travel-advisor-production/dynatrace/paas-token \
  --region us-east-1
```

## Architecture

### Resources Created
- **EC2 Instance**: Amazon Linux 2023 with Python 3.9
- **IAM Role**: Permissions for Bedrock, S3, SSM
- **Security Group**: Port 8080 for application access
- **SSM Parameters**: Secure storage for Dynatrace tokens

### Network Configuration
- **Port 8080**: Application HTTP access (0.0.0.0/0)
- **SSM Session Manager**: Secure shell access (no SSH keys needed)

### Application Stack
- **FastAPI**: Web framework
- **Uvicorn**: ASGI server
- **LangChain**: AI orchestration
- **AWS Bedrock**: LLM provider
- **Traceloop SDK**: OpenTelemetry instrumentation
- **Dynatrace OneAgent**: Full-stack monitoring

## Security Best Practices

1. **Tokens**: Never commit tokens to version control
2. **SSM Parameters**: Tokens stored securely in AWS Systems Manager
3. **IAM Roles**: Least-privilege permissions
4. **Security Groups**: Restrict access as needed
5. **Session Manager**: No SSH keys required

## Cost Estimation

### Monthly Costs (us-east-1)
- **EC2 t3.micro**: ~$7.50/month (730 hours)
- **EBS Storage**: ~$0.80/month (8 GB)
- **Data Transfer**: Variable (first 1 GB free)
- **Bedrock API**: Pay per request
- **Total**: ~$10-15/month for demo usage

### Cost Optimization
- Use t3.micro for demos
- Stop instance when not in use
- Delete stack when finished

## Support

For issues or questions:
1. Check deployment logs: `/var/log/user-data.log`
2. Review application logs: `/var/log/travel-advisor/app.log`
3. Verify all 4 fixes are applied in the template
4. Ensure S3 bucket has app.zip uploaded

## Version History

- **v1.0**: Initial production-ready deployment with all 4 fixes
  - Fix #1: Python packages for ec2-user
  - Fix #2: OneAgent URL correction
  - Fix #3: File creation syntax
  - Fix #4: Environment file format

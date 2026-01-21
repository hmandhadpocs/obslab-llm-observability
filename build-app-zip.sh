#!/bin/bash
# Build app.zip for EC2 deployment
# This creates a zip file with only the application code needed to run on EC2

set -e

echo "=========================================================================================================="
echo "BUILDING APP.ZIP FOR EC2 DEPLOYMENT"
echo "=========================================================================================================="
echo ""

# Remove old app.zip if it exists
rm -f app.zip

echo "Creating app.zip with all repository files..."
echo ""

# Create zip with all files in the current repo, excluding only build artifacts and git
zip -r app.zip . \
  -x "*.pyc" \
  -x "__pycache__/*" \
  -x "*/__pycache__/*" \
  -x "*.DS_Store" \
  -x ".git/*" \
  -x ".gitignore" \
  -x "venv/*" \
  -x "env/*" \
  -x "ENV/*" \
  -x ".env" \
  -x "app.zip"

echo ""
echo "=========================================================================================================="
echo "APP.ZIP CREATED SUCCESSFULLY"
echo "=========================================================================================================="
echo ""

# Show contents
echo "Contents of app.zip:"
unzip -l app.zip

echo ""
echo "File size:"
ls -lh app.zip

echo ""
echo "=========================================================================================================="
echo "NEXT STEPS"
echo "=========================================================================================================="
echo ""
echo "Upload to S3:"
echo "  aws s3 cp app.zip s3://travel-advisor-769137404290/app.zip"
echo ""
echo "Verify upload:"
echo "  aws s3 ls s3://travel-advisor-769137404290/app.zip"
echo ""
echo "=========================================================================================================="

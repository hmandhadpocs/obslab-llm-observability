# Changes and Fixes Log

This document tracks all modifications, fixes, and improvements made to the EasyTravel Bedrock repository.

---

## 🎯 KEY FINDING: How to Trigger Davis AI Problems (Jan 18, 2026)

### ⚠️ CRITICAL: Service Anomaly Detection Settings Required

**The Problem**: Davis AI was not detecting problems despite 100% error rates.

**Root Cause**: Automatic anomaly detection requires services to run for **20% of a week (33.6 hours)** before enabling. New services or services with insufficient runtime will NOT trigger problems using automatic baselining.

**The Solution**: Configure **Fixed Thresholds** in Dynatrace service settings.

### 🔑 Required Configuration (Settings > Anomaly detection > Services)

**Failure Rate Detection Settings**:
```
Detection mode: Fixed thresholds (NOT automatic baselining)
Threshold: 50% failure rate
Minimum traffic: 10 requests per minute
Abnormal state duration: 1 minute
Sensitivity: High
```

**Why This Works**:
- ✅ Bypasses the 34-hour runtime requirement
- ✅ Works immediately for new services
- ✅ High sensitivity = Fast detection (1-2 minutes)
- ✅ No baseline learning period needed
- ✅ Perfect for testing, demos, and new deployments

### 📋 Step-by-Step Setup

1. **Navigate to Settings**:
   - Settings (gear icon) → Anomaly detection → Services
   - Select `travel-advisor` service (or configure globally)

2. **Configure Failure Rate Detection**:
   - Detection mode: **Fixed thresholds**
   - Threshold: **50%**
   - Minimum traffic: **10 requests per minute**
   - Abnormal state duration: **1 minute**
   - Sensitivity: **High**

3. **Save and Test**:
   - Run `completion-error-test.sh`
   - Problems detected within 1-2 minutes

### ✅ Test That Works: `completion-error-test.sh`

**What It Does**:
- Generates 100% HTTP 500 errors on `/api/v1/completion` endpoint
- Uses invalid pipeline names: "invalid", "broken", "error", "fail", "wrong", "bad"
- Runs for 15 minutes at ~3 requests/second (180 req/min)
- Far exceeds 50% threshold and 10 req/min minimum

**Results**:
- ✅ Detected 2 problems: Failure rate increase + Response time degradation
- ✅ Detection time: 1-2 minutes after test started
- ✅ Workflows triggered automatically

### 🚀 Quick Start for Next Time

```bash
# 1. Ensure service settings are configured (see above)

# 2. Start the app
source .env && source venv/bin/activate && python app.py

# 3. Run the error test
bash completion-error-test.sh

# 4. Check Dynatrace Problems view within 1-2 minutes
```

### 📚 Key Learnings

**Why Previous Tests Failed**:
1. ❌ Automatic baselining requires 34 hours of runtime
2. ❌ New services don't have sufficient baseline data
3. ❌ Low sensitivity requires too much statistical confidence
4. ❌ Problem suppression from previously closed problems

**Why This Test Succeeded**:
1. ✅ Fixed thresholds bypass runtime requirement
2. ✅ High sensitivity enables fast detection
3. ✅ 100% error rate far exceeds 50% threshold
4. ✅ 180 req/min far exceeds 10 req/min minimum

### ⚠️ Important Notes

**For Production**:
- Consider **Medium sensitivity** instead of High (fewer false positives)
- Adjust threshold based on acceptable error rate (e.g., 10% for stricter monitoring)
- Increase abnormal state duration to 3-5 minutes for stability

**AWS DevOps Agent Integration**:
- Requires app deployed on AWS infrastructure (EC2, ECS, EKS)
- Local deployments won't trigger DevOps Agent (no AWS resources detected)
- Workflow 03 correctly skips when no AWS resources found

---

## Historical Changes

### 2026-01-18: Telemetry Export Fix
- **Problem**: OTEL endpoint returning 404 errors
- **Solution**: Updated `.env` to include `/api/v2/otlp` path
- **Result**: Telemetry now flowing successfully to Dynatrace

### 2026-01-17: Initial Setup
- Created `.kiro/steering/` documentation (product.md, tech.md, structure.md)
- Configured AWS Bedrock with Nova Lite model
- Fixed `models/bedrock.py` for AWS session token support
- Imported AWS Bedrock dashboard into Dynatrace
- Configured AWS DevOps Agent workflows (01, 02, 03)
- Fixed workflow permissions and credentials

### Key Files
- `completion-error-test.sh` - Test script that successfully triggers Davis AI problems
- `changesandfixes.md` - This file
- `.env` - Environment configuration with correct OTEL endpoint
- `app.py` - Application with OpenTelemetry instrumentation
- `build.sh` - Container build script

---

**REMEMBER**: The key to triggering Davis AI problems for new services is configuring **Fixed Thresholds with High Sensitivity** in the service anomaly detection settings. This bypasses the 34-hour runtime requirement.


---

## Summary

**What We Achieved**:
- ✅ Identified why Davis AI wasn't detecting problems (34-hour runtime requirement)
- ✅ Found the solution: Fixed thresholds with high sensitivity
- ✅ Successfully triggered 2 Davis AI problems (failure rate + response time)
- ✅ Documented complete setup process for future use

**Essential Files Kept**:
- `completion-error-test.sh` - Working test script
- `changesandfixes.md` - This documentation
- `build.sh` - Container build script
- `.env` - Environment configuration
- `app.py` - Application code

**Cleaned Up**:
- Removed redundant test scripts
- Removed log files
- Removed setup scripts (no longer needed)

**Next Time**: Just configure the service settings as documented above and run `completion-error-test.sh`. Problems will be detected within 1-2 minutes.


---

## 🔧 How to Trigger AWS DevOps Agent

### Why DevOps Agent Didn't Trigger Locally

**Workflow 03 Message**: "There were no aws resources, no need to investigate from AWS"

**Reason**: The app runs locally on macOS, not on AWS infrastructure. Workflow 03 checks for AWS resources (EC2, ECS, EKS, Lambda, RDS) and only triggers DevOps Agent if AWS resources are involved in the problem.

### Solution: Deploy to AWS Infrastructure

To trigger AWS DevOps Agent, deploy the application to AWS so Dynatrace can detect AWS resources:

#### Option 1: AWS ECS (Easiest)
- Deploy containerized app to ECS Fargate or EC2
- Install Dynatrace OneAgent on ECS
- Dynatrace detects ECS tasks as AWS resources
- See `deploy-to-ecs.md` for complete guide

**Quick Steps**:
```bash
# Build and push to ECR
./build.sh
aws ecr create-repository --repository-name travel-advisor
# Tag and push image

# Create ECS task definition with Dynatrace OneAgent
# Deploy ECS service
# Run completion-error-test.sh
```

#### Option 2: AWS EKS (Already Configured)
- Deploy to real EKS cluster (not Kind)
- Install Dynatrace Operator on EKS
- Dynatrace detects EKS pods as AWS resources
- See `deploy-to-eks.md` for complete guide

**Quick Steps**:
```bash
# Create EKS cluster
eksctl create cluster --name travel-advisor-cluster --region us-east-1

# Install Dynatrace Operator
kubectl apply -f https://github.com/Dynatrace/dynatrace-operator/releases/latest/download/kubernetes.yaml

# Deploy application
kubectl apply -f deployment/travel-advisor.yaml

# Run completion-error-test.sh
```

#### Option 3: AWS EC2
- Deploy app to EC2 instance
- Install Dynatrace OneAgent on EC2
- Dynatrace detects EC2 instance as AWS resource

### What Workflow 03 Checks

Workflow 03 looks for:
- **EC2 instances** hosting the service
- **ECS tasks** running the container
- **EKS pods** in AWS-managed Kubernetes
- **Lambda functions** executing the code
- **RDS databases** connected to the service
- **Other AWS services** in the dependency chain

If any AWS resources are detected, Workflow 03 triggers DevOps Agent for investigation.

### Verification Steps

After deploying to AWS:

1. **Check Dynatrace Infrastructure View**:
   - Navigate to: Infrastructure > Containers (for ECS/EKS)
   - Or: Infrastructure > Hosts (for EC2)
   - Verify AWS resources appear

2. **Check Service Metadata**:
   - Navigate to: Services > travel-advisor
   - Look for AWS metadata (cluster name, instance ID, region)

3. **Trigger Problem**:
   - Run `completion-error-test.sh`
   - Wait 1-2 minutes for Davis AI detection

4. **Check Workflow 03 Logs**:
   - Should show: "AWS resources detected: [resource details]"
   - DevOps Agent webhook should be called
   - Investigation results in 5-15 minutes

### Cost Considerations

**ECS Fargate**: ~$0.04/hour per task
**EKS**: ~$0.10/hour control plane + ~$0.04/hour per node
**EC2 t3.micro**: ~$0.01/hour

**Recommendation**: Deploy only when testing DevOps Agent integration, then tear down to save costs.

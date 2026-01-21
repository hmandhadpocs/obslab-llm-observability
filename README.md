# EasyTravel Bedrock - Travel Advisor

AI-powered travel advisor demo application showcasing comprehensive observability patterns for LLM applications using AWS Bedrock, OpenTelemetry, and Dynatrace.

> **Note**
> This product is not officially supported by Dynatrace!

## What This Application Does

This is a **demo application** that provides AI-generated travel advice using Amazon Bedrock foundation models. It demonstrates best practices for implementing full-stack observability in production AI applications.

### Key Features

- **AI-Powered Travel Advice**: Uses AWS Bedrock (Nova Lite) to generate personalized travel recommendations
- **Multiple AI Pipelines**: 
  - Basic prompting
  - RAG (Retrieval-Augmented Generation) with FAISS vector store
  - Agentic workflows with tool calling
- **User Feedback Collection**: Thumbs up/down feedback tracking
- **Web Interface**: FastAPI backend with static HTML/CSS frontend

## Observability Stack

### OpenTelemetry (OTLP)
- **Distributed Tracing**: Full request traces from user input through LLM responses
- **Span Instrumentation**: Automatic and manual span creation for all AI operations
- **Metrics Export**: Delta aggregation for performance metrics
- **Traceloop SDK**: Specialized LLM observability instrumentation

### Dynatrace OneAgent
- **Infrastructure Monitoring**: Host-level metrics, process monitoring
- **Log Collection**: Application and system logs
- **Network Monitoring**: Connection tracking and service dependencies
- **Real User Monitoring**: Frontend performance tracking

### What Gets Monitored
- LLM request/response latency and token usage
- AI pipeline execution traces (prompt → model → response)
- User feedback events (positive/negative ratings)
- HTTP endpoint performance
- AWS Bedrock API calls
- Vector database operations (RAG pipeline)
- Application errors and exceptions

## Deployment Options

### AWS EC2 Production Deployment

Deploy to AWS EC2 with full observability using CloudFormation. The automated deployment includes:

- **Infrastructure**: EC2 instance (t3.medium), VPC, Security Groups, IAM roles
- **Application**: Python 3.9, FastAPI, all dependencies
- **Observability**: Dynatrace OneAgent + OpenTelemetry/OTLP export
- **Monitoring**: CloudWatch logs, SSM Session Manager access

**Prerequisites:**
- AWS CLI configured with credentials
- S3 bucket with application code (`app.zip`)
- Dynatrace tenant with API and PaaS tokens
- AWS Bedrock access enabled

**Quick Deploy:**
```bash
./deploy-production.sh
```

The script will prompt you for:
- Stack name (default: `travel-advisor-prod`)
- AWS region (default: `us-east-1`)
- S3 bucket name
- Dynatrace tenant URL
- API and PaaS tokens

**What Gets Deployed:**
1. EC2 instance with Amazon Linux 2023
2. Application code from S3
3. Python dependencies installation
4. Dynatrace OneAgent (infrastructure monitoring)
5. Application service with systemd
6. OTLP trace export to Dynatrace

**Deployment Time:** ~20 minutes

**Access:**
- Application: `http://<EC2-PUBLIC-IP>:8080`
- Logs: AWS Systems Manager Session Manager
- Monitoring: Dynatrace tenant

For detailed instructions, see [DEPLOYMENT-GUIDE.md](DEPLOYMENT-GUIDE.md).

### Try it yourself

* Explore our sample dashboards on the [Dynatrace Playground](https://dt-url.net/v203wj2)
* Implement AI observability in your environments with our detailed [Dynatrace Documentation](https://dt-url.net/oi23w9x)


## Technology Stack

- **Language**: Python 3.9
- **Web Framework**: FastAPI + Uvicorn
- **LLM Provider**: AWS Bedrock (Nova Lite, Titan Embeddings)
- **AI Framework**: LangChain
- **Vector Store**: FAISS (for RAG)
- **Observability**: OpenTelemetry + Traceloop SDK + Dynatrace OneAgent
- **Infrastructure**: AWS EC2 (Amazon Linux 2023)

## Load Testing

Two load testing scripts are included:

**Success Scenario:**
```bash
./baseline-load-test.sh
```
Generates successful requests with positive feedback for 5 minutes.

**Error Scenario:**
```bash
./completion-error-test.sh
```
Generates 100% error rate using invalid pipeline names for 15 minutes.

## Configure Bedrock

You can follow the [Amazon Getting Started guide](https://docs.aws.amazon.com/bedrock/latest/userguide/getting-started.html)
to get access to an Amazon Bedrock foundation model, or deploy your own custom model.


## Quick Start - GitHub Codespaces

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://github.com/codespaces/new/Dynatrace/obslab-llm-observability?ref=amazon-bedrock)

---

## Developer Information

### Run Locally

You can start the application locally by running the following command.

```bash
export AWS_EMBEDDING_MODEL=<YOUR_AWS_BEDROCK_EMBEDDING_MODEL> 
export AWS_MODEL=<YOUR_AWS_BEDROCK_MODEL> 
export AWS_GUARDRAIL_ID=<OTIONAL_YOUR_AWS_BEDROCK_GUARDRAIL> 
export AWS_DEFAULT_REGION=<YOUR_AWS_REGION> 
export AWS_ACCESS_KEY_ID=<YOUR_AWS_KEY> 
export AWS_SECRET_ACCESS_KEY=<YOUR_AWS_SECRET> 
export OTEL_ENDPOINT=https://<YOUR_DT_TENANT>.live.dynatrace.com/api/v2/otlp
export API_TOKEN=<YOUR_DT_TOKEN>
python app.py
```

---

## Architecture

The application uses a **pipeline-based architecture** where different AI processing strategies are implemented as pluggable pipelines:

- **Basic Pipeline**: Simple prompt-based completion
- **RAG Pipeline**: Retrieval-Augmented Generation using FAISS vector store with travel destination data
- **Agentic Pipeline**: Agent-based workflow with tool calling (city validation, travel advice, movie quotes)

All pipelines implement a common interface and are fully instrumented with OpenTelemetry for end-to-end observability.

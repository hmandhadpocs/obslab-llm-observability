# Technology Stack

## Core Technologies

- **Language**: Python 3.9
- **Web Framework**: FastAPI 0.115.1
- **Server**: Uvicorn 0.29.0
- **AI/ML Framework**: LangChain 0.3.14
- **LLM Provider**: AWS Bedrock (via boto3)
- **Observability**: OpenTelemetry via Traceloop SDK 0.50.1

## Key Libraries

- `boto3` - AWS SDK for Bedrock integration
- `langchain` & `langchain-aws` - LLM orchestration and AWS integration
- `faiss-cpu` - Vector similarity search for RAG
- `beautifulsoup4` & `lxml` - HTML parsing for document loading
- `traceloop-sdk` - OpenTelemetry instrumentation for LLMs

## Container & Deployment

- **Container Runtime**: Podman (multi-arch: linux/amd64, linux/arm64)
- **Orchestration**: Kubernetes (Kind for local development)
- **Base Image**: python:3.9.20-bookworm

## Common Commands

### Local Development
```bash
# Run locally (requires AWS and Dynatrace credentials)
python app.py
```

### Build & Deploy
```bash
# Build multi-arch container
./build.sh

# Deploy to local Kind cluster
kind create cluster --config .devcontainer/kind-cluster.yml --wait 300s
.devcontainer/deployment.sh
```

### Dependencies
```bash
# Install Python dependencies
pip install -r requirements.txt

# Install documentation dependencies
pip install -r requirements-docs.txt
```

## Environment Configuration

Required environment variables:
- `AWS_EMBEDDING_MODEL`, `AWS_MODEL`, `AWS_DEFAULT_REGION`
- `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`
- `OTEL_ENDPOINT`, `API_TOKEN` (Dynatrace)
- Optional: `AWS_GUARDRAIL_ID`

## OpenTelemetry Configuration

- Metrics temporality: Delta aggregation (`OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE=delta`)
- Traceloop telemetry disabled (`TRACELOOP_TELEMETRY=false`)
- Service name: `travel-advisor`, version: `0.3.0`

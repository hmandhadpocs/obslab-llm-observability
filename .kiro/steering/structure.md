# Project Structure

## Architecture Pattern

The application follows a **pipeline-based architecture** where different AI processing strategies are implemented as pluggable pipelines. All pipelines implement a common `Pipeline` interface with a `start(model, prompt)` method.

## Directory Organization

### Core Application
- `app.py` - FastAPI application entry point, API endpoints, OpenTelemetry initialization
- `Dockerfile` - Container image definition

### Models (`/models`)
Model adapters for LLM providers. Each model implements the `Model` interface.
- `bedrock.py` - AWS Bedrock integration with both native SDK and LangChain wrappers

### Pipelines (`/pipeline`)
Different AI processing strategies, all implementing the `Pipeline` interface:
- `basic.py` - Simple prompt-based completion
- `langchain.py` - RAG implementation using FAISS vector store
- `agentic.py` - Agent-based workflow with tool calling

### Tools (`/tools`)
LangChain tools for agentic pipeline:
- `valid_city.py` - City validation tool
- `travel_advice.py` - Travel advice retrieval tool
- `movie_sentence.py` - Movie quote generation tool

### Utilities (`/utils`)
- `secrets.py` - Secret management (environment variables or file-based)
- `__init__.py` - Common utilities like `format_message()`

### Static Assets
- `/public` - Frontend HTML, CSS, images, favicon
- `/destinations` - HTML files with travel destination data for RAG

### Deployment
- `/deployment` - Kubernetes manifests (travel-advisor.yaml, load.yaml)
- `/.devcontainer` - Dev container configuration, deployment scripts, Kind cluster config
- `/run-locally` - Local OpenTelemetry collector configuration

### Documentation
- `/docs` - MkDocs documentation source
- `mkdocs.yaml` - Documentation site configuration
- `/dynatrace` - Dynatrace dashboards for various backends (Bedrock, OpenAI, Weaviate, k6)

## Code Conventions

### Pipeline Registration
Pipelines are registered in `app.py` in the `pipelines` dictionary:
```python
pipelines = {
    "none": basic,
    "rag": langchain,
    "agentic": agentic,
}
```

### OpenTelemetry Instrumentation
- Use `@workflow` decorator for high-level workflows
- Use `@otel_tracer.start_as_current_span()` for manual span creation
- Tracer instances: `otel_tracer` (global), pipeline-specific tracers in each pipeline class

### Model Interface
All models must implement:
- `chat(prompt)` - Direct chat completion
- `embedding(prompt)` - Generate embeddings
- `langchain_llm()` - Return LangChain-compatible LLM
- `langchain_embedding()` - Return LangChain-compatible embeddings

### Pipeline Interface
All pipelines must implement:
- `start(model: Model, prompt: str)` - Execute the pipeline and return formatted response

### Response Format
All pipeline responses should use `utils.format_message()` for consistent formatting.


## Change Tracking

All changes, fixes, and improvements to this repository should be documented in `changesandfixes.md` at the root level. Do not create unnecessary markdown files for documentation - use the single changelog file to track all modifications as work progresses.

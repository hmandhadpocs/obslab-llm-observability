import boto3
import json
import os

from models import Model
from utils.secrets import read_secret

from langchain_aws.embeddings.bedrock import BedrockEmbeddings
from langchain_aws.llms.bedrock import BedrockLLM


class Bedrock(Model):

    def __init__(self) -> None:
        super().__init__()
        key = os.environ.get("AWS_ACCESS_KEY_ID", read_secret("aws-key"))
        sec = os.environ.get("AWS_SECRET_ACCESS_KEY", read_secret("aws-secret"))
        token = os.environ.get("AWS_SESSION_TOKEN", None)
        self.__embedding_model = os.environ.get(
            "AWS_EMBEDDING_MODEL", "amazon.titan-embed-text-v1"
        )
        self.__model = os.environ.get("AWS_MODEL", "amazon.titan-text-lite-v1")
        self.__guardrail_id = os.environ.get("AWS_GUARDRAIL_ID", "")

        # Build client config
        client_config = {
            "service_name": "bedrock-runtime",
            "region_name": os.environ.get("AWS_DEFAULT_REGION", "eu-central-1"),
            "aws_access_key_id": key,
            "aws_secret_access_key": sec,
        }
        
        # Add session token if present (for temporary credentials)
        if token:
            client_config["aws_session_token"] = token

        self.__client = boto3.client(**client_config)
        self.__langchain_embedding = BedrockEmbeddings(
            client=self.__client,
            model_id=self.__embedding_model,
        )
        self.__langchain_llm = BedrockLLM(
            client=self.__client,
            model_id=self.__model,
        )

    def embedding(self, prompt):
        native_request = {"inputText": prompt}
        request = json.dumps(native_request)
        response = self.__client.invoke_model(
            modelId=self.__embedding_model, body=request
        )
        embed = json.loads(response["body"].read())
        return embed["embedding"]

    def chat(self, prompt) -> str:
        # Different models use different request formats
        # Nova models use messages format, Titan uses inputText format
        if "nova" in self.__model.lower():
            # AWS Nova format
            native_request = {
                "messages": [
                    {
                        "role": "user",
                        "content": [{"text": prompt}]
                    }
                ],
                "inferenceConfig": {
                    "max_new_tokens": 512,
                    "temperature": 0.5,
                }
            }
        else:
            # Amazon Titan format
            native_request = {
                "inputText": prompt,
                "textGenerationConfig": {
                    "maxTokenCount": 512,
                    "temperature": 0.5,
                },
            }
        
        request = json.dumps(native_request)
        if self.__guardrail_id and self.__guardrail_id != "":
            api_response = self.__client.invoke_model(
                modelId=self.__model,
                body=request,
                guardrailIdentifier=self.__guardrail_id,
                guardrailVersion="DRAFT",
                trace="ENABLED",
            )
        else:
            api_response = self.__client.invoke_model(
                modelId=self.__model,
                body=request,
            )
        response = json.loads(api_response["body"].read())
        
        # Parse response based on model type
        if "nova" in self.__model.lower():
            return response["output"]["message"]["content"][0]["text"]
        else:
            return response["results"][0]["outputText"]

    def langchain_embedding(self):
        return self.__langchain_embedding

    def langchain_llm(self):
        return self.__langchain_llm

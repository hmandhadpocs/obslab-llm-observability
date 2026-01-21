import boto3
import json
import os

from models import Model

from langchain_aws.embeddings.bedrock import BedrockEmbeddings
from langchain_aws.llms.bedrock import BedrockLLM


class Bedrock(Model):

    def __init__(self) -> None:
        super().__init__()
        self.__embedding_model = os.environ.get(
            "AWS_EMBEDDING_MODEL", "amazon.titan-embed-text-v1"
        )
        self.__model = os.environ.get("AWS_MODEL", "amazon.titan-text-lite-v1")
        self.__guardrail_id = os.environ.get("AWS_GUARDRAIL_ID", "")

        # On EC2, boto3 automatically uses IAM role credentials
        # No need to pass access keys
        self.__client = boto3.client(
            service_name="bedrock-runtime",
            region_name=os.environ.get("AWS_DEFAULT_REGION", "us-east-1"),
        )
        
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
        model_response = json.loads(response["body"].read())
        embedding = model_response["embedding"]
        return embedding

    def chat(self, prompt):
        # Check if using Nova model (requires messages format)
        if "nova" in self.__model.lower():
            native_request = {
                "messages": [
                    {
                        "role": "user",
                        "content": [{"text": prompt}]
                    }
                ],
                "inferenceConfig": {
                    "max_new_tokens": 512,
                    "temperature": 0.5
                }
            }
        else:
            # Titan format
            native_request = {
                "inputText": prompt,
                "textGenerationConfig": {
                    "maxTokenCount": 512,
                    "temperature": 0.5,
                },
            }

        request = json.dumps(native_request)

        if self.__guardrail_id:
            api_response = self.__client.invoke_model(
                modelId=self.__model,
                body=request,
                guardrailIdentifier=self.__guardrail_id,
                guardrailVersion="DRAFT",
            )
        else:
            api_response = self.__client.invoke_model(
                modelId=self.__model, body=request
            )

        response_body = json.loads(api_response.get("body").read())
        
        # Handle Nova response format
        if "nova" in self.__model.lower():
            if response_body.get("stopReason") == "guardrail_intervened":
                return "Sorry, I can't answer that question."
            else:
                return response_body.get("output", {}).get("message", {}).get("content", [{}])[0].get("text", "")
        else:
            # Handle Titan response format
            finish_reason = response_body.get("results")[0].get("completionReason")
            if finish_reason == "GUARDRAIL_INTERVENED":
                return "Sorry, I can't answer that question."
            else:
                return response_body.get("results")[0].get("outputText")

    def langchain_llm(self):
        return self.__langchain_llm

    def langchain_embedding(self):
        return self.__langchain_embedding

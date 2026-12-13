import asyncio
import logging
import os
from pathlib import Path

import httpx
import yaml
from fastapi import HTTPException
from openai import BadRequestError
from vcr.request import Request

import run
from src.agents import agents
from src.agents.patch_vcr import VCR_MATCH_THRESHOLD, body_similarity


model = os.environ["LLM_MODEL"].replace("/", "_")
cassette = Path("fixtures/vcr_cassettes") / f"{model}_cassette.yaml"
interactions = yaml.safe_load(cassette.read_text(encoding="utf-8"))["interactions"]
recordings = [(Request(**entry["request"]), entry["response"]) for entry in interactions]


def replay(request):
    # Use the upstream matcher without patching HTTPX for unrelated requests.
    incoming = Request(request.method, str(request.url), request.read(), {})
    scores = ((body_similarity(recorded, incoming), reply) for recorded, reply in recordings)
    score, reply = max(scores, key=lambda match: match[0])
    if score >= VCR_MATCH_THRESHOLD:
        logging.info("Replayed a recorded model response (score=%.4f)", score)
        return httpx.Response(reply["status"]["code"], content=reply["body"]["string"])
    return httpx.Response(
        400,
        json={"error": {"code": "demo_replay_miss", "message": "No recorded response for this prompt."}},
    )


async def replay_async(request):
    await request.aread()
    return replay(request)


sync_client = httpx.Client(transport=httpx.MockTransport(replay))
async_client = httpx.AsyncClient(transport=httpx.MockTransport(replay_async))


class ReplayModel(agents.ChatLLM):
    def __init__(self):
        super().__init__(
            http_client=sync_client,
            http_async_client=async_client,
        )


class ReplayAgent(agents.Agent):
    async def handle_prompt(self, request: agents.ChatRequest):
        try:
            return await super().handle_prompt(request)
        except HTTPException as error:
            cause = error.__cause__
            if isinstance(cause, BadRequestError) and cause.code == "demo_replay_miss":
                message = "This lab replays recorded answers. Click a Sample question below to start a fresh chat."
                return {"response": {"messages": [{"role": "assistant", "content": message}]}}
            raise


# Keep the pinned application's server, tool calls and telemetry initialization.
agents.ChatLLM = ReplayModel
run.Agent = ReplayAgent
asyncio.run(run.start_servers())

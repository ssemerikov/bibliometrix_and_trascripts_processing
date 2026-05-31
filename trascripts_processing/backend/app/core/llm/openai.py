"""OpenAI adapter — direct GPT-4o access via the official SDK."""

from __future__ import annotations

import time

from openai import AsyncOpenAI

from app.core.llm.base import GenerationResult, LLMProvider, Message


class OpenAIProvider(LLMProvider):
    name = "openai"

    def __init__(self, api_key: str, default_model: str, timeout: float = 120.0):
        if not api_key:
            raise ValueError("OPENAI_API_KEY is required for OpenAIProvider")
        self._client = AsyncOpenAI(api_key=api_key, timeout=timeout)
        self._default_model = default_model

    async def complete(
        self,
        prompt: str,
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
        system: str | None = None,
    ) -> GenerationResult:
        messages: list[Message] = []
        if system:
            messages.append(Message(role="system", content=system))
        messages.append(Message(role="user", content=prompt))
        return await self.chat(
            messages, model=model, max_tokens=max_tokens, temperature=temperature
        )

    async def chat(
        self,
        messages: list[Message],
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
    ) -> GenerationResult:
        model_id = model or self._default_model
        started = time.perf_counter()
        response = await self._client.chat.completions.create(
            model=model_id,
            messages=[{"role": m.role, "content": m.content} for m in messages],
            max_tokens=max_tokens,
            temperature=temperature,
        )
        elapsed_ms = int((time.perf_counter() - started) * 1000)
        choice = response.choices[0]
        usage = response.usage
        return GenerationResult(
            text=choice.message.content or "",
            model=response.model,
            provider=self.name,
            latency_ms=elapsed_ms,
            prompt_tokens=getattr(usage, "prompt_tokens", None),
            completion_tokens=getattr(usage, "completion_tokens", None),
            raw=response.model_dump() if hasattr(response, "model_dump") else {},
        )

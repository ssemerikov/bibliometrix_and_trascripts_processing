"""OpenRouter adapter — gateway to 50+ remote models via one API key.

OpenRouter exposes an OpenAI-compatible chat-completions endpoint, which lets
the benchmark fan out across providers (GPT-4o, Claude, Gemini, DeepSeek,
Qwen, Llama, Mistral, ...) without per-provider SDK bookkeeping.
"""

from __future__ import annotations

import time

import httpx

from app.core.llm.base import GenerationResult, LLMProvider, Message


class OpenRouterProvider(LLMProvider):
    name = "openrouter"
    _endpoint = "https://openrouter.ai/api/v1/chat/completions"

    def __init__(self, api_key: str, default_model: str, timeout: float = 120.0):
        if not api_key:
            raise ValueError("OPENROUTER_API_KEY is required for OpenRouterProvider")
        self._api_key = api_key
        self._default_model = default_model
        self._client = httpx.AsyncClient(
            timeout=timeout,
            headers={
                "Authorization": f"Bearer {api_key}",
                "HTTP-Referer": "https://github.com/oksanich/edumatgen",
                "X-Title": "EduMatGen",
            },
        )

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
        payload = {
            "model": model_id,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
            "max_tokens": max_tokens,
            "temperature": temperature,
        }
        started = time.perf_counter()
        response = await self._client.post(self._endpoint, json=payload)
        response.raise_for_status()
        elapsed_ms = int((time.perf_counter() - started) * 1000)
        data = response.json()
        choice = data["choices"][0]
        usage = data.get("usage", {})
        return GenerationResult(
            text=choice["message"]["content"],
            model=data.get("model", model_id),
            provider=self.name,
            latency_ms=elapsed_ms,
            prompt_tokens=usage.get("prompt_tokens"),
            completion_tokens=usage.get("completion_tokens"),
            raw=data,
        )

    async def aclose(self) -> None:
        await self._client.aclose()

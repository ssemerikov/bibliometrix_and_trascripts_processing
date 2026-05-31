"""Ollama adapter — local LLM baseline (open-source models on-host).

Used as the reproducible baseline in the multi-model benchmark (chap 3.2).
Talks to Ollama's HTTP API; no SDK dependency.
"""

from __future__ import annotations

import time

import httpx

from app.core.llm.base import GenerationResult, LLMProvider, Message


class OllamaProvider(LLMProvider):
    name = "ollama"

    def __init__(self, base_url: str, default_model: str, timeout: float = 120.0):
        self._base_url = base_url.rstrip("/")
        self._default_model = default_model
        self._client = httpx.AsyncClient(timeout=timeout)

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
            "stream": False,
            "options": {
                "temperature": temperature,
                "num_predict": max_tokens,
            },
        }
        started = time.perf_counter()
        response = await self._client.post(f"{self._base_url}/api/chat", json=payload)
        response.raise_for_status()
        elapsed_ms = int((time.perf_counter() - started) * 1000)
        data = response.json()
        return GenerationResult(
            text=data["message"]["content"],
            model=model_id,
            provider=self.name,
            latency_ms=elapsed_ms,
            prompt_tokens=data.get("prompt_eval_count"),
            completion_tokens=data.get("eval_count"),
            raw=data,
        )

    async def aclose(self) -> None:
        await self._client.aclose()

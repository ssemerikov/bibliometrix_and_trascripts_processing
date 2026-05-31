"""Anthropic adapter — Claude Sonnet 4.6 with optional prompt caching.

Uses the official ``anthropic`` SDK. Prompt caching is enabled by default
because in the benchmark harness many requests share a long system preamble
(e.g. methodological instructions, rubric), and caching cuts cost / latency
substantially.
"""

from __future__ import annotations

import time

from anthropic import AsyncAnthropic

from app.core.llm.base import GenerationResult, LLMProvider, Message


class AnthropicProvider(LLMProvider):
    name = "anthropic"

    def __init__(
        self,
        api_key: str,
        default_model: str,
        enable_prompt_cache: bool = True,
        timeout: float = 120.0,
    ):
        if not api_key:
            raise ValueError("ANTHROPIC_API_KEY is required for AnthropicProvider")
        self._client = AsyncAnthropic(api_key=api_key, timeout=timeout)
        self._default_model = default_model
        self._enable_prompt_cache = enable_prompt_cache

    async def complete(
        self,
        prompt: str,
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
        system: str | None = None,
    ) -> GenerationResult:
        messages = [Message(role="user", content=prompt)]
        return await self._invoke(
            messages,
            system=system,
            model=model,
            max_tokens=max_tokens,
            temperature=temperature,
        )

    async def chat(
        self,
        messages: list[Message],
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
    ) -> GenerationResult:
        # Anthropic's messages API accepts only user/assistant in the messages
        # list; a leading system message is hoisted to the top-level field.
        system_msg = None
        body: list[Message] = []
        for m in messages:
            if m.role == "system" and system_msg is None:
                system_msg = m.content
            else:
                body.append(m)
        return await self._invoke(
            body,
            system=system_msg,
            model=model,
            max_tokens=max_tokens,
            temperature=temperature,
        )

    async def _invoke(
        self,
        messages: list[Message],
        *,
        system: str | None,
        model: str | None,
        max_tokens: int,
        temperature: float,
    ) -> GenerationResult:
        model_id = model or self._default_model
        kwargs: dict = {
            "model": model_id,
            "max_tokens": max_tokens,
            "temperature": temperature,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
        }
        if system is not None:
            if self._enable_prompt_cache:
                # Mark the system preamble as a cache breakpoint so repeated
                # calls with the same long system prompt hit the cache.
                kwargs["system"] = [
                    {"type": "text", "text": system, "cache_control": {"type": "ephemeral"}}
                ]
            else:
                kwargs["system"] = system

        started = time.perf_counter()
        response = await self._client.messages.create(**kwargs)
        elapsed_ms = int((time.perf_counter() - started) * 1000)

        text = "".join(block.text for block in response.content if hasattr(block, "text"))
        usage = response.usage
        return GenerationResult(
            text=text,
            model=response.model,
            provider=self.name,
            latency_ms=elapsed_ms,
            prompt_tokens=getattr(usage, "input_tokens", None),
            completion_tokens=getattr(usage, "output_tokens", None),
            raw=response.model_dump() if hasattr(response, "model_dump") else {},
        )

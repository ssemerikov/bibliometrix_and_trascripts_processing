"""Contract tests for the LLMProvider abstraction.

The fake provider lets us exercise the public surface (chat, complete,
GenerationResult shape) without any network calls. This keeps `pytest`
fast and CI-friendly; real-provider integration tests live separately and
are gated by environment variables.
"""

from __future__ import annotations

import pytest

from app.core.llm.base import GenerationResult, LLMProvider, Message


class FakeProvider(LLMProvider):
    name = "fake"

    async def complete(
        self,
        prompt: str,
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
        system: str | None = None,
    ) -> GenerationResult:
        return GenerationResult(
            text=f"echo:{prompt}",
            model=model or "fake-model",
            provider=self.name,
            latency_ms=1,
            prompt_tokens=len(prompt.split()),
            completion_tokens=1,
        )

    async def chat(
        self,
        messages: list[Message],
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
    ) -> GenerationResult:
        joined = " | ".join(f"{m.role}:{m.content}" for m in messages)
        return GenerationResult(
            text=f"chat-echo:{joined}",
            model=model or "fake-model",
            provider=self.name,
            latency_ms=1,
            prompt_tokens=sum(len(m.content.split()) for m in messages),
            completion_tokens=1,
        )


@pytest.mark.asyncio
async def test_complete_returns_generation_result():
    p = FakeProvider()
    result = await p.complete("hello")
    assert isinstance(result, GenerationResult)
    assert result.provider == "fake"
    assert "hello" in result.text


@pytest.mark.asyncio
async def test_chat_concatenates_messages():
    p = FakeProvider()
    result = await p.chat(
        [Message(role="system", content="sys"), Message(role="user", content="hi")]
    )
    assert "system:sys" in result.text
    assert "user:hi" in result.text


@pytest.mark.asyncio
async def test_generation_result_total_tokens():
    p = FakeProvider()
    result = await p.complete("one two three")
    assert result.total_tokens == 4  # 3 prompt + 1 completion

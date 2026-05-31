"""Tests for the code-example generation module."""

from __future__ import annotations

import pytest

from app.core.llm.base import GenerationResult, LLMProvider, Message
from app.modules.gen_examples import gen_examples


class _CapturingProvider(LLMProvider):
    name = "stub"

    def __init__(self, payload: str = '{"examples": []}'):
        self._payload = payload
        self.last_messages: list[Message] | None = None

    async def complete(self, *args, **kwargs):
        raise NotImplementedError

    async def chat(self, messages, *, model=None, max_tokens=1024, temperature=0.0):
        self.last_messages = list(messages)
        return GenerationResult(
            text=self._payload,
            model=model or "stub-model",
            provider=self.name,
            latency_ms=4,
        )


@pytest.mark.asyncio
async def test_gen_examples_default_parameters_thread_into_prompt():
    provider = _CapturingProvider()
    result = await gen_examples(
        provider=provider,
        topic="Цикл for",
        grade_level="7",
    )
    assert result.provider == "stub"
    user_msg = next(m for m in provider.last_messages if m.role == "user")
    assert "Цикл for" in user_msg.content
    assert "Python" in user_msg.content  # default language_target
    assert "3" in user_msg.content  # default num_examples


@pytest.mark.asyncio
async def test_gen_examples_passes_custom_language_target():
    provider = _CapturingProvider()
    await gen_examples(
        provider=provider,
        topic="Variables",
        grade_level="5",
        language_target="JavaScript",
        num_examples=4,
    )
    user_msg = next(m for m in provider.last_messages if m.role == "user")
    assert "JavaScript" in user_msg.content
    assert "4" in user_msg.content


@pytest.mark.asyncio
async def test_gen_examples_rejects_zero_count():
    provider = _CapturingProvider()
    with pytest.raises(ValueError, match=">= 1"):
        await gen_examples(
            provider=provider,
            topic="t",
            grade_level="7",
            num_examples=0,
        )

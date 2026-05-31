"""Tests for the multi-source aggregation module."""

from __future__ import annotations

import pytest

from app.core.llm.base import GenerationResult, LLMProvider, Message
from app.modules.aggregate import _format_sources, aggregate


class _CapturingProvider(LLMProvider):
    """LLMProvider stub that records the messages it received."""

    name = "stub"

    def __init__(self, payload: str = "stub-aggregated-output"):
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
            latency_ms=5,
            prompt_tokens=42,
            completion_tokens=21,
        )


def test_format_sources_numbers_each_block():
    block = _format_sources(["alpha", "beta", "gamma"])
    assert "#1:\nalpha" in block
    assert "#2:\nbeta" in block
    assert "#3:\ngamma" in block
    # Blocks separated by blank line so the LLM sees clear boundaries.
    assert "\n\n" in block


@pytest.mark.asyncio
async def test_aggregate_threads_sources_into_user_prompt():
    provider = _CapturingProvider()
    result = await aggregate(
        provider=provider,
        sources=["Source-A on lists", "Source-B on lists"],
        topic="Списки у Python",
        grade_level="7",
    )
    assert result.provider == "stub"
    assert provider.last_messages is not None
    user_msg = next(m for m in provider.last_messages if m.role == "user")
    assert "Source-A on lists" in user_msg.content
    assert "Source-B on lists" in user_msg.content
    assert "Списки у Python" in user_msg.content


@pytest.mark.asyncio
async def test_aggregate_rejects_empty_sources():
    provider = _CapturingProvider()
    with pytest.raises(ValueError, match="at least one source"):
        await aggregate(
            provider=provider,
            sources=[],
            topic="t",
            grade_level="7",
        )

"""Tests for the LLM-based translation module."""

from __future__ import annotations

import pytest

from app.core.llm.base import GenerationResult, LLMProvider, Message
from app.modules.i18n_llm import translate


class _CapturingProvider(LLMProvider):
    name = "stub"

    def __init__(self, payload: str = "translated-output"):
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
            latency_ms=3,
        )


@pytest.mark.asyncio
async def test_translate_ua_to_en_uses_uk_prompt():
    provider = _CapturingProvider(payload="The for loop")
    result = await translate(
        provider=provider,
        text="Цикл for",
        source_lang="uk",
        target_lang="en",
    )
    assert result.text == "The for loop"
    # System prompt should be in Ukrainian when source = uk.
    system_msg = next(m for m in provider.last_messages if m.role == "system")
    assert "перекладач" in system_msg.content or "Ти" in system_msg.content


@pytest.mark.asyncio
async def test_translate_en_to_ua_uses_en_prompt():
    provider = _CapturingProvider(payload="Цикл for")
    await translate(
        provider=provider,
        text="The for loop",
        source_lang="en",
        target_lang="uk",
    )
    system_msg = next(m for m in provider.last_messages if m.role == "system")
    # English-source prompt should select the EN system text.
    assert "translator" in system_msg.content.lower() or "you are" in system_msg.content.lower()


@pytest.mark.asyncio
async def test_translate_threads_text_into_user_prompt():
    """Brand-preservation is enforced by the prompt template — verify the
    target text actually reaches the user message so the model sees what
    not to translate."""
    provider = _CapturingProvider()
    await translate(
        provider=provider,
        text="Використовуйте ChatGPT і Claude разом з Python.",
        source_lang="uk",
        target_lang="en",
    )
    user_msg = next(m for m in provider.last_messages if m.role == "user")
    assert "ChatGPT" in user_msg.content
    assert "Claude" in user_msg.content
    assert "Python" in user_msg.content


@pytest.mark.asyncio
async def test_translate_rejects_same_source_and_target():
    provider = _CapturingProvider()
    with pytest.raises(ValueError, match="must differ"):
        await translate(
            provider=provider,
            text="text",
            source_lang="uk",
            target_lang="uk",
        )


@pytest.mark.asyncio
async def test_translate_rejects_empty_text():
    provider = _CapturingProvider()
    with pytest.raises(ValueError, match="non-empty"):
        await translate(
            provider=provider,
            text="   ",
            source_lang="uk",
            target_lang="en",
        )

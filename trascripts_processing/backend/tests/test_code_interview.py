"""Tests for the interview-coding module."""

from __future__ import annotations

import json

import pytest

from app.core.llm.base import GenerationResult, LLMProvider, Message
from app.modules.code_interview import (
    Code,
    CodingResult,
    _extract_json,
    code_transcript,
)


class _StubProvider(LLMProvider):
    """LLMProvider stub that returns a fixed payload (configurable per test)."""

    name = "stub"

    def __init__(self, payload: str):
        self._payload = payload

    async def complete(self, prompt, *, model=None, max_tokens=1024, temperature=0.0, system=None):
        return self._build_result(model)

    async def chat(self, messages, *, model=None, max_tokens=1024, temperature=0.0):
        return self._build_result(model)

    def _build_result(self, model: str | None) -> GenerationResult:
        return GenerationResult(
            text=self._payload,
            model=model or "stub-model",
            provider=self.name,
            latency_ms=10,
            prompt_tokens=100,
            completion_tokens=50,
        )


# --- _extract_json ----------------------------------------------------------


def test_extract_json_passes_through_plain():
    assert _extract_json('{"a": 1}') == '{"a": 1}'


def test_extract_json_strips_markdown_fence():
    text = '```json\n{"a": 1}\n```'
    assert _extract_json(text) == '{"a": 1}'


def test_extract_json_strips_bare_fence():
    text = '```\n{"a": 1}\n```'
    assert _extract_json(text) == '{"a": 1}'


# --- code_transcript happy path --------------------------------------------


_VALID_PAYLOAD = json.dumps(
    {
        "informant_id": "T1",
        "codes": [
            {
                "quote": "так як мені трошки лінь робити тести",
                "code": "лінь робити тести",
                "theme": "Економія часу через AI-генерацію",
            },
            {
                "quote": "я підпошу до нього питання",
                "code": "усне опитування для верифікації",
                "theme": "Перевірка розуміння через діалог",
            },
        ],
    },
    ensure_ascii=False,
)


@pytest.mark.asyncio
async def test_code_transcript_parses_valid_json():
    run = await code_transcript(
        informant_id="T1",
        informant_brief="test informant",
        transcript="дослівний транскрипт",
        provider=_StubProvider(_VALID_PAYLOAD),
    )
    assert isinstance(run.result, CodingResult)
    assert run.result.informant_id == "T1"
    assert len(run.result.codes) == 2
    assert all(isinstance(c, Code) for c in run.result.codes)
    assert run.result.codes[0].code == "лінь робити тести"
    assert run.raw.provider == "stub"
    assert run.raw.total_tokens == 150


@pytest.mark.asyncio
async def test_code_transcript_strips_markdown_fence():
    fenced = f"```json\n{_VALID_PAYLOAD}\n```"
    run = await code_transcript(
        informant_id="T1",
        informant_brief="b",
        transcript="t",
        provider=_StubProvider(fenced),
    )
    assert len(run.result.codes) == 2


@pytest.mark.asyncio
async def test_code_transcript_overrides_informant_id_on_mismatch():
    """If the model returns wrong informant_id, we rewrite it to the requested one."""
    payload = _VALID_PAYLOAD.replace('"T1"', '"WRONG"', 1)
    run = await code_transcript(
        informant_id="T1",
        informant_brief="b",
        transcript="t",
        provider=_StubProvider(payload),
    )
    assert run.result.informant_id == "T1"


# --- error paths -----------------------------------------------------------


@pytest.mark.asyncio
async def test_code_transcript_rejects_non_json():
    with pytest.raises(ValueError, match="non-JSON"):
        await code_transcript(
            informant_id="T1",
            informant_brief="b",
            transcript="t",
            provider=_StubProvider("not json at all"),
        )


@pytest.mark.asyncio
async def test_code_transcript_rejects_missing_quote_field():
    bad = json.dumps(
        {"informant_id": "T1", "codes": [{"code": "x", "theme": "y"}]}, ensure_ascii=False
    )
    with pytest.raises(Exception):  # pydantic ValidationError
        await code_transcript(
            informant_id="T1",
            informant_brief="b",
            transcript="t",
            provider=_StubProvider(bad),
        )


# --- prompt template renders consistently ----------------------------------


@pytest.mark.asyncio
async def test_code_transcript_passes_informant_brief_to_provider():
    """Confirm the brief threads into the rendered prompt the LLM sees."""

    captured = {}

    class _CapturingProvider(LLMProvider):
        name = "capturing"

        async def complete(self, *args, **kwargs):
            raise NotImplementedError

        async def chat(self, messages: list[Message], **kwargs):
            captured["messages"] = messages
            return GenerationResult(
                text=_VALID_PAYLOAD,
                model="cap",
                provider=self.name,
                latency_ms=1,
            )

    await code_transcript(
        informant_id="T1",
        informant_brief="UNIQUE_BRIEF_TOKEN_42",
        transcript="some transcript",
        provider=_CapturingProvider(),
    )
    user_msg = next(m for m in captured["messages"] if m.role == "user")
    assert "UNIQUE_BRIEF_TOKEN_42" in user_msg.content
    assert "some transcript" in user_msg.content

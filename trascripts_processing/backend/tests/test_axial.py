"""Tests for the round-2 axial coding helper."""

from __future__ import annotations

import json

import pytest

from app.core.llm.base import GenerationResult, LLMProvider
from app.modules.code_interview import CodingResult
from app.modules.code_interview.axial import (
    Category,
    Codebook,
    axial_synthesize,
)


class _StubProvider(LLMProvider):
    name = "stub"

    def __init__(self, payload: str):
        self._payload = payload

    async def complete(self, *args, **kwargs):
        raise NotImplementedError

    async def chat(self, messages, *, model=None, max_tokens=1024, temperature=0.0):
        return GenerationResult(
            text=self._payload,
            model=model or "stub-model",
            provider=self.name,
            latency_ms=5,
        )


_AXIAL_PAYLOAD = json.dumps(
    {
        "categories": [
            {
                "name": "Інтеграція ChatGPT у підготовку матеріалів вчителем",
                "description": "Учителі делегують генерацію тестів і конспектів моделям.",
                "codes": ["лінь робити тести", "генерація конспектів", "генерація тестів"],
                "informants": ["T1", "T3", "T6"],
                "representative_quotes": [
                    {"quote": "мені трошки лінь робити тести", "informant_id": "T1"}
                ],
            },
            {
                "name": "Верифікація самостійності через діалог",
                "description": "Перевірка розуміння коду учня через усне опитування.",
                "codes": ["підпошу до нього питання", "поясни як працює"],
                "informants": ["T1", "T3", "T5", "T6"],
                "representative_quotes": [
                    {"quote": "я підпошу до нього питання", "informant_id": "T1"}
                ],
            },
        ]
    },
    ensure_ascii=False,
)


_R1 = [
    CodingResult.model_validate(
        {
            "informant_id": "T1",
            "codes": [
                {"quote": "лінь робити тести", "code": "лінь робити тести", "theme": "AI as time-saver"},
                {"quote": "я підпошу до нього питання", "code": "усне опитування", "theme": "verification"},
            ],
        }
    )
]


@pytest.mark.asyncio
async def test_axial_returns_categories():
    codebook, raw = await axial_synthesize(
        round1_results=_R1,
        provider=_StubProvider(_AXIAL_PAYLOAD),
    )
    assert isinstance(codebook, Codebook)
    assert len(codebook.categories) == 2
    assert isinstance(codebook.categories[0], Category)
    assert "T1" in codebook.categories[0].informants
    assert codebook.categories[0].representative_quotes[0].informant_id == "T1"
    assert raw.provider == "stub"


@pytest.mark.asyncio
async def test_axial_accepts_dict_inputs():
    raw_dicts = [r.model_dump() for r in _R1]
    codebook, _ = await axial_synthesize(
        round1_results=raw_dicts,
        provider=_StubProvider(_AXIAL_PAYLOAD),
    )
    assert len(codebook.categories) == 2


@pytest.mark.asyncio
async def test_axial_strips_markdown_fence():
    fenced = f"```json\n{_AXIAL_PAYLOAD}\n```"
    codebook, _ = await axial_synthesize(
        round1_results=_R1,
        provider=_StubProvider(fenced),
    )
    assert len(codebook.categories) == 2

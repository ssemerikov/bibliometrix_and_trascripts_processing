"""Round-2 axial-coding helper (alongside the round-1 open coding)."""

from __future__ import annotations

import json
from typing import Any

from pydantic import BaseModel, Field

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.code_interview import CodingResult, _extract_json, _repair_invalid_escapes
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("code_interview_axial")


class RepresentativeQuote(BaseModel):
    quote: str
    informant_id: str


class Category(BaseModel):
    name: str = Field(min_length=1)
    description: str
    codes: list[str]
    informants: list[str]
    representative_quotes: list[RepresentativeQuote]


class Codebook(BaseModel):
    categories: list[Category]


async def axial_synthesize(
    *,
    round1_results: list[CodingResult] | list[dict[str, Any]],
    provider: LLMProvider,
    model: str | None = None,
    num_categories: int = 10,
    language: str = "uk",
) -> tuple[Codebook, GenerationResult]:
    # Accept either parsed CodingResult objects or raw dicts.
    payload: list[dict[str, Any]] = [
        r.model_dump() if isinstance(r, CodingResult) else r for r in round1_results
    ]
    codes_json = json.dumps(payload, ensure_ascii=False, indent=2)
    rendered = _TEMPLATE.render(
        language=language,
        codes_json=codes_json,
        num_categories=str(num_categories),
    )
    raw = await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        model=model,
        max_tokens=8192,
        temperature=0.1,
    )
    text = _extract_json(raw.text)
    try:
        data = json.loads(text)
    except json.JSONDecodeError:
        data = json.loads(_repair_invalid_escapes(text))
    return Codebook.model_validate(data), raw

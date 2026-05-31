"""LLM-assisted thematic coding of interview transcripts (Braun & Clarke).

Round 1 — open coding. Each call processes one transcript and returns a list
of (quote, code, theme) triples. Round 2 (axial coding) is a separate module
that synthesises the round-1 output into the final codebook.

Methodological note: this is the *core methodological contribution* of
chapter 2 / Paper B. The procedure is reproducible: same prompt template,
same transcript, same model & seed → same coding output. Variance across
models becomes itself an artifact for the codebook (Round 2).
"""

from __future__ import annotations

import json
import re
from dataclasses import dataclass

from pydantic import BaseModel, Field

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("code_interview_open")


class Code(BaseModel):
    quote: str = Field(min_length=1)
    code: str = Field(min_length=1)
    theme: str = Field(min_length=1)


class CodingResult(BaseModel):
    informant_id: str
    codes: list[Code]


@dataclass(frozen=True, slots=True)
class CodingRun:
    """One coding run = parsed CodingResult plus the raw GenerationResult.

    Keeping both lets the bench harness compare models on identical input
    without losing access to model/latency/token metadata for cost analysis.
    """

    result: CodingResult
    raw: GenerationResult


_JSON_FENCE = re.compile(r"```(?:json)?\s*(.+?)```", re.DOTALL)
# JSON valid escape characters per RFC 8259 §7.
_INVALID_ESCAPE = re.compile(r'\\(?!["\\/bfnrtu])')


def _extract_json(text: str) -> str:
    """Strip markdown fences if the model decided to wrap output despite the prompt."""
    match = _JSON_FENCE.search(text)
    return match.group(1).strip() if match else text.strip()


def _repair_invalid_escapes(payload: str) -> str:
    """Double-escape any backslash that doesn't begin a valid JSON escape.

    Cloud LLMs occasionally emit literal Windows-style paths or regex backslashes
    inside string values without escaping them; the resulting payload is rejected
    by strict ``json.loads``. We repair by promoting bare ``\\X`` (where X is not
    one of the valid JSON escape characters) into ``\\\\X``.
    """
    return _INVALID_ESCAPE.sub(r"\\\\", payload)


async def code_transcript(
    *,
    informant_id: str,
    informant_brief: str,
    transcript: str,
    provider: LLMProvider,
    model: str | None = None,
    language: str = "uk",
) -> CodingRun:
    rendered = _TEMPLATE.render(
        language=language,
        informant_id=informant_id,
        informant_brief=informant_brief,
        transcript=transcript,
    )
    raw = await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        model=model,
        max_tokens=4096,
        temperature=0.1,
    )
    payload = _extract_json(raw.text)
    try:
        data = json.loads(payload)
    except json.JSONDecodeError:
        try:
            data = json.loads(_repair_invalid_escapes(payload))
        except json.JSONDecodeError as exc:
            raise ValueError(
                f"Model {raw.model!r} returned non-JSON output for {informant_id!r}: "
                f"{exc.msg} at pos {exc.pos}"
            ) from exc
    result = CodingResult.model_validate(data)
    if result.informant_id != informant_id:
        # Don't fail hard — log via dataclass; just rewrite to keep mapping clean.
        result = result.model_copy(update={"informant_id": informant_id})
    return CodingRun(result=result, raw=raw)

"""Test-bank generation module."""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("gen_tests_topic")


async def generate_test_bank(
    *,
    topic: str,
    grade_level: str,
    provider: LLMProvider,
    num_mcq: int = 5,
    num_open: int = 3,
    num_code: int = 2,
    language: str = "uk",
) -> GenerationResult:
    rendered = _TEMPLATE.render(
        language=language,
        topic=topic,
        grade_level=grade_level,
        num_mcq=str(num_mcq),
        num_open=str(num_open),
        num_code=str(num_code),
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=3072,
        temperature=0.3,
    )

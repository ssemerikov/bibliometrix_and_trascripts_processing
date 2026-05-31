"""Lesson-plan summarisation module.

Reads a YAML prompt template, renders with user-provided variables, dispatches
to the configured LLMProvider.
"""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("summarize_lesson")


async def summarize_lesson(
    *,
    topic: str,
    grade_level: str,
    source: str,
    provider: LLMProvider,
    language: str = "uk",
) -> GenerationResult:
    rendered = _TEMPLATE.render(
        language=language,
        topic=topic,
        grade_level=grade_level,
        source=source,
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=2048,
        temperature=0.2,
    )

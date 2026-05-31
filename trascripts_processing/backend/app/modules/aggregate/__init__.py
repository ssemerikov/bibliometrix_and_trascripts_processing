"""Aggregate module — synthesise a single material from multiple sources.

Each source is rendered as a numbered block (\\#1, \\#2, ...). The prompt
instructs the model to preserve explicit references ([\\#N]) wherever sources
disagree, so the teacher can trace any consolidated fact back to its origin.
"""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("aggregate_lesson")


def _format_sources(sources: list[str]) -> str:
    """Render sources as a numbered block with explicit delimiters.

    The numbering starts at 1 — the prompt template references sources as
    [\\#N] in user-facing instructions, so we keep the same convention here.
    """
    blocks: list[str] = []
    for idx, src in enumerate(sources, start=1):
        blocks.append(f"#{idx}:\n{src.strip()}")
    return "\n\n".join(blocks)


async def aggregate(
    *,
    provider: LLMProvider,
    sources: list[str],
    topic: str,
    grade_level: str,
    language: str = "uk",
) -> GenerationResult:
    if not sources:
        raise ValueError("aggregate() requires at least one source")
    rendered = _TEMPLATE.render(
        language=language,
        topic=topic,
        grade_level=grade_level,
        sources_block=_format_sources(sources),
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=3072,
        temperature=0.2,
    )

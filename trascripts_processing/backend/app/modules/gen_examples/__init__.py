"""Code-example generation module.

Produces ``num_examples`` examples of varying complexity in a target
programming language, each accompanied by a teacher-facing commentary
(what is demonstrated, typical student mistakes, classroom usage).
Output is JSON; downstream consumers may render it as Markdown or feed
it into the ``export`` module.
"""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("gen_examples")


async def gen_examples(
    *,
    provider: LLMProvider,
    topic: str,
    grade_level: str,
    language_target: str = "Python",
    num_examples: int = 3,
    language: str = "uk",
) -> GenerationResult:
    if num_examples < 1:
        raise ValueError("num_examples must be >= 1")
    rendered = _TEMPLATE.render(
        language=language,
        topic=topic,
        grade_level=grade_level,
        language_target=language_target,
        num_examples=str(num_examples),
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=2560,
        temperature=0.3,
    )

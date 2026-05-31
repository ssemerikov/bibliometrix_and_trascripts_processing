"""Authorship-verification module.

Generates dialogue questions that a teacher can ask to check whether a
student understands code they submitted. Directly addresses the
«перевірка самостійності» motif from interviews T1, T3, T6.
"""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("verify_authorship")


async def generate_check_questions(
    *,
    code: str,
    grade_level: str,
    provider: LLMProvider,
    num_questions: int = 5,
    language: str = "uk",
) -> GenerationResult:
    rendered = _TEMPLATE.render(
        language=language,
        code=code,
        grade_level=grade_level,
        num_questions=str(num_questions),
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=1536,
        temperature=0.4,
    )

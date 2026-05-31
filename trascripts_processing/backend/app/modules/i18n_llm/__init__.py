"""LLM-based translation module.

Primary direction is Ukrainian as the *source* of generated lesson plans;
this module is invoked when the teacher requests an English/Polish/German
version of an already-generated material. Brand and model names are not
translated; terms without a target-language equivalent are transliterated
with the original in parentheses (handled by the prompt template, not by
post-processing).
"""

from __future__ import annotations

from app.core.llm import GenerationResult, LLMProvider, Message
from app.modules.prompt_loader import load_template

_TEMPLATE = load_template("i18n_translate")


async def translate(
    *,
    provider: LLMProvider,
    text: str,
    source_lang: str = "uk",
    target_lang: str = "en",
    domain: str = "освітній",
) -> GenerationResult:
    if not text.strip():
        raise ValueError("translate() requires non-empty text")
    if source_lang == target_lang:
        raise ValueError(
            f"source_lang and target_lang must differ (both = {source_lang!r})"
        )
    # Prompt template is bilingual (uk/en) — pick the prompt language by the
    # *source* language so the model sees instructions in the language it is
    # translating *from* (best contextual priming for direct lexical
    # alignment). Default to uk if source is not one we have a prompt for.
    prompt_lang = "uk" if source_lang == "uk" else "en"
    rendered = _TEMPLATE.render(
        language=prompt_lang,
        text=text,
        source_lang=source_lang,
        target_lang=target_lang,
        domain=domain,
    )
    return await provider.chat(
        [
            Message(role="system", content=rendered.system),
            Message(role="user", content=rendered.user),
        ],
        max_tokens=4096,
        temperature=0.1,
    )

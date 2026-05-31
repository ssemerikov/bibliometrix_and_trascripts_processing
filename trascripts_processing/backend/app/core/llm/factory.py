"""Provider factory — chooses the adapter based on Settings.default_provider.

Modules import :func:`get_provider` and don't care which backend they get.
The benchmark harness uses :func:`make_provider` directly to enumerate all
backends for the comparison run.
"""

from __future__ import annotations

from functools import lru_cache

from app.core.config import ProviderName, Settings, get_settings
from app.core.llm.anthropic import AnthropicProvider
from app.core.llm.base import LLMProvider
from app.core.llm.ollama import OllamaProvider
from app.core.llm.openai import OpenAIProvider
from app.core.llm.openrouter import OpenRouterProvider


def make_provider(name: ProviderName, settings: Settings | None = None) -> LLMProvider:
    s = settings or get_settings()
    match name:
        case "ollama":
            return OllamaProvider(
                base_url=s.ollama_base_url, default_model=s.ollama_default_model
            )
        case "openrouter":
            return OpenRouterProvider(
                api_key=s.openrouter_api_key or "",
                default_model=s.openrouter_default_model,
            )
        case "anthropic":
            return AnthropicProvider(
                api_key=s.anthropic_api_key or "",
                default_model=s.anthropic_default_model,
                enable_prompt_cache=s.anthropic_enable_prompt_cache,
            )
        case "openai":
            return OpenAIProvider(
                api_key=s.openai_api_key or "",
                default_model=s.openai_default_model,
            )


@lru_cache(maxsize=1)
def get_provider() -> LLMProvider:
    """Return the default provider as configured in settings."""
    return make_provider(get_settings().default_provider)

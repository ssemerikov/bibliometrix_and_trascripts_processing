"""LLMProvider abstraction and concrete adapters."""

from app.core.llm.base import GenerationResult, LLMProvider, Message
from app.core.llm.factory import get_provider

__all__ = ["LLMProvider", "GenerationResult", "Message", "get_provider"]

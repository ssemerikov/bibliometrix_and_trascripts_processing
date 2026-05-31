"""Abstract base class for all LLM providers.

The four concrete adapters (Ollama, OpenRouter, Anthropic, OpenAI) share this
interface so that doмain modules and the benchmark harness can be written
once and run against any backend without code changes.
"""

from __future__ import annotations

from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import Literal

Role = Literal["system", "user", "assistant"]


@dataclass(frozen=True, slots=True)
class Message:
    role: Role
    content: str


@dataclass(frozen=True, slots=True)
class GenerationResult:
    text: str
    model: str
    provider: str
    latency_ms: int
    prompt_tokens: int | None = None
    completion_tokens: int | None = None
    raw: dict = field(default_factory=dict)

    @property
    def total_tokens(self) -> int | None:
        if self.prompt_tokens is None or self.completion_tokens is None:
            return None
        return self.prompt_tokens + self.completion_tokens


class LLMProvider(ABC):
    """Single API for all LLM backends.

    Concrete adapters must implement :meth:`complete` (single-prompt) and
    :meth:`chat` (multi-turn conversation). Both return a :class:`GenerationResult`
    that uniformly carries the response, model identifier, latency, and token
    counts where available — these fields feed the bench harness in
    `app/evaluator/`.
    """

    name: str = "base"

    @abstractmethod
    async def complete(
        self,
        prompt: str,
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
        system: str | None = None,
    ) -> GenerationResult: ...

    @abstractmethod
    async def chat(
        self,
        messages: list[Message],
        *,
        model: str | None = None,
        max_tokens: int = 1024,
        temperature: float = 0.0,
    ) -> GenerationResult: ...

    async def aclose(self) -> None:
        """Release underlying HTTP/SDK resources. Override if needed."""
        return None

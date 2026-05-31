"""Loader for YAML-based prompt templates.

Templates live in ``backend/prompts/<module>.yaml`` with the schema::

    name: summarize_lesson
    description: ...
    variables: [name, level]
    languages:
      uk:
        system: |
          ...
        user_template: |
          ...
      en:
        system: |
          ...
        user_template: |
          ...

The same module can have several templates (e.g. tests, code examples).
Rendering substitutes ``{variable}`` placeholders via ``str.format``.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import yaml

PROMPTS_DIR = Path(__file__).resolve().parents[2] / "prompts"


@dataclass(frozen=True, slots=True)
class RenderedPrompt:
    system: str
    user: str


@dataclass(frozen=True, slots=True)
class PromptTemplate:
    name: str
    description: str
    variables: tuple[str, ...]
    languages: dict[str, dict[str, str]]

    def render(self, *, language: str = "uk", **variables: str) -> RenderedPrompt:
        if language not in self.languages:
            raise KeyError(
                f"Template '{self.name}' has no language '{language}'. "
                f"Available: {sorted(self.languages)}"
            )
        missing = set(self.variables) - set(variables)
        if missing:
            raise ValueError(
                f"Template '{self.name}' missing variables: {sorted(missing)}"
            )
        lang = self.languages[language]
        return RenderedPrompt(
            system=lang["system"].format(**variables),
            user=lang["user_template"].format(**variables),
        )


def load_template(path: str | Path) -> PromptTemplate:
    p = Path(path) if Path(path).is_absolute() else PROMPTS_DIR / path
    if not p.suffix:
        p = p.with_suffix(".yaml")
    raw = yaml.safe_load(p.read_text(encoding="utf-8"))
    return PromptTemplate(
        name=raw["name"],
        description=raw.get("description", ""),
        variables=tuple(raw.get("variables", [])),
        languages={lang: payload for lang, payload in raw["languages"].items()},
    )

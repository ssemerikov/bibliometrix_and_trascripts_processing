"""Application configuration loaded from environment variables."""

from __future__ import annotations

from functools import lru_cache
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict

ProviderName = Literal["ollama", "openrouter", "anthropic", "openai"]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    # Postgres
    postgres_host: str = "localhost"
    postgres_port: int = 5432
    postgres_db: str = "edumatgen"
    postgres_user: str = "edumatgen"
    postgres_password: str = "edumatgen_dev_password"

    # Qdrant
    qdrant_host: str = "localhost"
    qdrant_port: int = 6333
    qdrant_collection: str = "edumatgen_chunks"

    # LLM providers
    ollama_base_url: str = "http://localhost:11434"
    ollama_default_model: str = "qwen2.5:7b-instruct"

    openrouter_api_key: str | None = None
    openrouter_default_model: str = "openai/gpt-4o"

    anthropic_api_key: str | None = None
    anthropic_default_model: str = "claude-sonnet-4-6"
    anthropic_enable_prompt_cache: bool = True

    openai_api_key: str | None = None
    openai_default_model: str = "gpt-4o"

    # App
    log_level: str = "INFO"
    default_provider: ProviderName = "ollama"

    @property
    def postgres_dsn(self) -> str:
        return (
            f"postgresql://{self.postgres_user}:{self.postgres_password}"
            f"@{self.postgres_host}:{self.postgres_port}/{self.postgres_db}"
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()

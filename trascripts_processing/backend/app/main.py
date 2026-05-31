"""FastAPI application entry point."""

from __future__ import annotations

import logging

from fastapi import FastAPI

from app import __version__
from app.api import generate, health
from app.core.config import get_settings


def create_app() -> FastAPI:
    settings = get_settings()
    logging.basicConfig(level=settings.log_level)

    app = FastAPI(
        title="EduMatGen",
        version=__version__,
        description=(
            "Intelligent service for automated educational content preparation. "
            "Артефакт розділу 3 кваліфікаційної роботи М. А. Оксаніча."
        ),
    )

    app.include_router(health.router)
    app.include_router(generate.router, prefix="/v1")
    return app


app = create_app()

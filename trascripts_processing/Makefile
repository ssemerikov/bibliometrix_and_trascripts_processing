.PHONY: up down logs install test lint format dev clean help

help:
	@echo "EduMatGen targets:"
	@echo "  make up        — start Postgres + Qdrant + Ollama via docker compose"
	@echo "  make down      — stop all containers"
	@echo "  make logs      — tail container logs"
	@echo "  make install   — install backend deps (editable)"
	@echo "  make dev       — start FastAPI with hot-reload"
	@echo "  make test      — run pytest"
	@echo "  make lint      — ruff check"
	@echo "  make format    — ruff format"
	@echo "  make clean     — remove __pycache__ and .pytest_cache"

up:
	docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -f

install:
	cd backend && pip install -e ".[dev]"

dev:
	cd backend && uvicorn app.main:app --reload --port 8000

test:
	cd backend && pytest -v

lint:
	cd backend && ruff check .

format:
	cd backend && ruff format .

clean:
	find backend -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find backend -type d -name .pytest_cache -exec rm -rf {} + 2>/dev/null || true
	find backend -type d -name .ruff_cache -exec rm -rf {} + 2>/dev/null || true

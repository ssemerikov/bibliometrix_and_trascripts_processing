"""Generation endpoints — first usable surface for module wiring.

Three working endpoints (rest are TODO):
  - POST /v1/summarize       — lesson plan from source text
  - POST /v1/tests           — test bank for topic
  - POST /v1/verify-authorship — dialogue questions for a code submission
"""

from __future__ import annotations

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.core.llm import LLMProvider, get_provider
from app.modules.gen_tests import generate_test_bank
from app.modules.summarize import summarize_lesson
from app.modules.verify_authorship import generate_check_questions

router = APIRouter(tags=["generate"])


# ---------------------------------------------------------------------------
# /summarize
# ---------------------------------------------------------------------------


class SummarizeRequest(BaseModel):
    topic: str
    grade_level: str = Field(description="Grade label, e.g. '7' or '5-9' or '10-11'")
    source: str
    language: str = "uk"


class GenerationResponse(BaseModel):
    text: str
    model: str
    provider: str
    latency_ms: int
    prompt_tokens: int | None = None
    completion_tokens: int | None = None


@router.post("/summarize", response_model=GenerationResponse)
async def summarize(
    body: SummarizeRequest, provider: LLMProvider = Depends(get_provider)
) -> GenerationResponse:
    result = await summarize_lesson(
        topic=body.topic,
        grade_level=body.grade_level,
        source=body.source,
        provider=provider,
        language=body.language,
    )
    return GenerationResponse(**result.__dict__)


# ---------------------------------------------------------------------------
# /tests
# ---------------------------------------------------------------------------


class TestsRequest(BaseModel):
    topic: str
    grade_level: str
    num_mcq: int = 5
    num_open: int = 3
    num_code: int = 2
    language: str = "uk"


@router.post("/tests", response_model=GenerationResponse)
async def tests(
    body: TestsRequest, provider: LLMProvider = Depends(get_provider)
) -> GenerationResponse:
    result = await generate_test_bank(
        topic=body.topic,
        grade_level=body.grade_level,
        num_mcq=body.num_mcq,
        num_open=body.num_open,
        num_code=body.num_code,
        provider=provider,
        language=body.language,
    )
    return GenerationResponse(**result.__dict__)


# ---------------------------------------------------------------------------
# /verify-authorship
# ---------------------------------------------------------------------------


class VerifyAuthorshipRequest(BaseModel):
    code: str
    grade_level: str
    num_questions: int = 5
    language: str = "uk"


@router.post("/verify-authorship", response_model=GenerationResponse)
async def verify_authorship(
    body: VerifyAuthorshipRequest, provider: LLMProvider = Depends(get_provider)
) -> GenerationResponse:
    result = await generate_check_questions(
        code=body.code,
        grade_level=body.grade_level,
        num_questions=body.num_questions,
        provider=provider,
        language=body.language,
    )
    return GenerationResponse(**result.__dict__)

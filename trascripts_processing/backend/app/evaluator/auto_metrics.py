"""Automatic agreement metrics for multi-model thematic coding.

The bench harness compares N models' round-1 codings and quantifies their
agreement at three levels:

  - **Code-level**: how many quote spans were independently coded by ≥k models
    (proxy for «what is unambiguously codable»).
  - **Theme-level**: pairwise Jaccard over the set of preliminary themes each
    model assigned for a given informant.
  - **Quote-level**: pairwise Jaccard over the set of verbatim quotes selected
    by each model for a given informant.

These are intentionally lightweight ⁠— ROUGE-L / BERTScore are reserved for
the chapter-3 generation benchmark (different task). For thematic coding the
question is «which segments are universally salient» and «which categories
emerge consistently», which Jaccard captures directly without an embedding
model dependency.

Output:
  - per-informant pairwise Jaccard matrices (quote-set, theme-set)
  - cross-model code-presence count per informant
  - flat CSV-friendly rows for downstream stats / pgfplots tables

Tested by ``tests/test_auto_metrics.py``.
"""

from __future__ import annotations

import re
from collections.abc import Iterable
from dataclasses import dataclass, field

from pydantic import BaseModel

from app.modules.code_interview import CodingResult


_WHITESPACE = re.compile(r"\s+")
_PUNCT_EDGES = re.compile(r"^[\s\"«»“”'‘’.,;:!?\-—–]+|[\s\"«»“”'‘’.,;:!?\-—–]+$")


def normalize_quote(s: str) -> str:
    """Lower-case + strip edge punctuation + collapse internal whitespace.

    Different models pick slightly different boundaries for the same span
    («так як мені трошки лінь» vs «мені трошки лінь робити тести»). The
    normaliser is intentionally permissive: it folds case and edge punctuation
    so that overlapping-but-not-identical extracts still count as the same
    quote.
    """
    if not s:
        return ""
    s = s.lower().strip()
    s = _WHITESPACE.sub(" ", s)
    s = _PUNCT_EDGES.sub("", s)
    return s


def normalize_theme(s: str) -> str:
    return _WHITESPACE.sub(" ", s.lower().strip()) if s else ""


def jaccard(a: Iterable[str], b: Iterable[str]) -> float:
    sa, sb = set(a), set(b)
    if not sa and not sb:
        return 1.0
    if not sa or not sb:
        return 0.0
    return len(sa & sb) / len(sa | sb)


@dataclass(slots=True)
class ModelCoding:
    """A single model's coding output for *one* informant, after normalisation."""

    model: str
    informant_id: str
    quotes: set[str] = field(default_factory=set)
    themes: set[str] = field(default_factory=set)
    n_codes: int = 0


def to_model_coding(model: str, result: CodingResult | dict) -> ModelCoding:
    if isinstance(result, CodingResult):
        codes = result.codes
        informant = result.informant_id
    else:
        codes = result.get("codes", [])
        informant = result.get("informant_id", "?")
    mc = ModelCoding(model=model, informant_id=informant)
    for c in codes:
        q = c.quote if hasattr(c, "quote") else c.get("quote", "")
        t = c.theme if hasattr(c, "theme") else c.get("theme", "")
        if q:
            mc.quotes.add(normalize_quote(q))
        if t:
            mc.themes.add(normalize_theme(t))
        mc.n_codes += 1
    return mc


class PairwiseAgreement(BaseModel):
    """Pairwise Jaccard score between two models on one informant."""

    informant_id: str
    model_a: str
    model_b: str
    quote_jaccard: float
    theme_jaccard: float
    n_codes_a: int
    n_codes_b: int


class CrossModelSummary(BaseModel):
    """All pairwise scores + per-informant code consensus counts."""

    informants: list[str]
    models: list[str]
    pairwise: list[PairwiseAgreement]
    quote_consensus_counts: dict[str, dict[int, int]]
    """For each informant, mapping {k: n_quotes_endorsed_by_at_least_k_models}."""


def pairwise_agreement(
    codings: list[ModelCoding],
) -> list[PairwiseAgreement]:
    """All distinct pairs of (modelA, modelB) for the same informant."""
    by_informant: dict[str, list[ModelCoding]] = {}
    for c in codings:
        by_informant.setdefault(c.informant_id, []).append(c)

    out: list[PairwiseAgreement] = []
    for informant_id, group in by_informant.items():
        group_sorted = sorted(group, key=lambda c: c.model)
        for i in range(len(group_sorted)):
            for j in range(i + 1, len(group_sorted)):
                a, b = group_sorted[i], group_sorted[j]
                out.append(
                    PairwiseAgreement(
                        informant_id=informant_id,
                        model_a=a.model,
                        model_b=b.model,
                        quote_jaccard=jaccard(a.quotes, b.quotes),
                        theme_jaccard=jaccard(a.themes, b.themes),
                        n_codes_a=a.n_codes,
                        n_codes_b=b.n_codes,
                    )
                )
    return out


def quote_consensus(
    codings: list[ModelCoding],
) -> dict[str, dict[int, int]]:
    """For each informant: how many quotes were chosen by ≥k models, for k=1..N."""
    by_informant: dict[str, list[ModelCoding]] = {}
    for c in codings:
        by_informant.setdefault(c.informant_id, []).append(c)

    out: dict[str, dict[int, int]] = {}
    for informant_id, group in by_informant.items():
        quote_models: dict[str, set[str]] = {}
        for mc in group:
            for q in mc.quotes:
                quote_models.setdefault(q, set()).add(mc.model)
        counts: dict[int, int] = {}
        n_models = len({mc.model for mc in group})
        for k in range(1, n_models + 1):
            counts[k] = sum(1 for endorsers in quote_models.values() if len(endorsers) >= k)
        out[informant_id] = counts
    return out


def summarise(
    codings_by_model: dict[str, list[CodingResult | dict]],
) -> CrossModelSummary:
    """Build the full cross-model summary from a {model_name: [CodingResult, ...]} map."""
    flat: list[ModelCoding] = []
    for model, results in codings_by_model.items():
        for r in results:
            flat.append(to_model_coding(model, r))
    pairs = pairwise_agreement(flat)
    consensus = quote_consensus(flat)
    informants = sorted({c.informant_id for c in flat})
    models = sorted(codings_by_model)
    return CrossModelSummary(
        informants=informants,
        models=models,
        pairwise=pairs,
        quote_consensus_counts=consensus,
    )

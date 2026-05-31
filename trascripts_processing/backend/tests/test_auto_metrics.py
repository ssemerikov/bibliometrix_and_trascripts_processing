"""Tests for the cross-model agreement evaluator."""

from __future__ import annotations

from app.evaluator.auto_metrics import (
    ModelCoding,
    jaccard,
    normalize_quote,
    normalize_theme,
    pairwise_agreement,
    quote_consensus,
    summarise,
    to_model_coding,
)
from app.modules.code_interview import CodingResult


def test_normalize_quote_strips_edges_and_case():
    assert normalize_quote("«Так як мені трошки ЛІНЬ робити тести.»") == "так як мені трошки лінь робити тести"
    assert normalize_quote("  лінь робити тести  ") == "лінь робити тести"
    assert normalize_quote("") == ""


def test_normalize_theme_lowercases_and_collapses_ws():
    assert normalize_theme("  Інтеграція  ChatGPT") == "інтеграція chatgpt"


def test_jaccard_basics():
    assert jaccard({}, {}) == 1.0
    assert jaccard({"a"}, set()) == 0.0
    assert jaccard({"a", "b", "c"}, {"b", "c", "d"}) == 2 / 4


def _result(informant_id, codes):
    return CodingResult.model_validate(
        {"informant_id": informant_id, "codes": codes}
    )


def test_to_model_coding_dedupes_quotes_and_themes():
    r = _result(
        "T1",
        [
            {"quote": "a b c", "code": "x", "theme": "T1"},
            {"quote": "A B C", "code": "y", "theme": "T1 "},  # case-insens dup
            {"quote": "different", "code": "z", "theme": "T2"},
        ],
    )
    mc = to_model_coding("modelA", r)
    assert mc.n_codes == 3
    assert mc.quotes == {"a b c", "different"}
    assert mc.themes == {"t1", "t2"}


def test_pairwise_agreement_one_informant_two_models():
    codings = [
        ModelCoding(model="A", informant_id="T1", quotes={"q1", "q2"}, themes={"t1"}, n_codes=2),
        ModelCoding(model="B", informant_id="T1", quotes={"q2", "q3"}, themes={"t1", "t2"}, n_codes=2),
    ]
    pairs = pairwise_agreement(codings)
    assert len(pairs) == 1
    p = pairs[0]
    assert p.model_a == "A" and p.model_b == "B"
    assert p.quote_jaccard == 1 / 3
    assert p.theme_jaccard == 1 / 2


def test_pairwise_agreement_three_models_one_informant():
    codings = [
        ModelCoding(model="A", informant_id="T1", quotes={"q1"}, themes={"t1"}, n_codes=1),
        ModelCoding(model="B", informant_id="T1", quotes={"q1"}, themes={"t1"}, n_codes=1),
        ModelCoding(model="C", informant_id="T1", quotes={"q2"}, themes={"t2"}, n_codes=1),
    ]
    pairs = pairwise_agreement(codings)
    assert len(pairs) == 3  # 3 choose 2


def test_quote_consensus_counts_endorsement_thresholds():
    codings = [
        ModelCoding(model="A", informant_id="T1", quotes={"q1", "q2"}, themes=set(), n_codes=2),
        ModelCoding(model="B", informant_id="T1", quotes={"q1", "q3"}, themes=set(), n_codes=2),
        ModelCoding(model="C", informant_id="T1", quotes={"q1"}, themes=set(), n_codes=1),
    ]
    consensus = quote_consensus(codings)
    assert consensus["T1"][1] == 3  # q1, q2, q3 — at least one model each
    assert consensus["T1"][2] == 1  # q1 only — at least two models
    assert consensus["T1"][3] == 1  # q1 only — all three


def test_summarise_end_to_end():
    by_model = {
        "modelA": [_result("T1", [{"quote": "q1", "code": "c1", "theme": "t1"}])],
        "modelB": [_result("T1", [{"quote": "q1", "code": "c1", "theme": "t2"}])],
    }
    summary = summarise(by_model)
    assert summary.informants == ["T1"]
    assert summary.models == ["modelA", "modelB"]
    assert len(summary.pairwise) == 1
    assert summary.pairwise[0].quote_jaccard == 1.0
    assert summary.pairwise[0].theme_jaccard == 0.0
    assert summary.quote_consensus_counts == {"T1": {1: 1, 2: 1}}

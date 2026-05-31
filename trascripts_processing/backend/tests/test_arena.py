"""Tests for arena.py and expert_form.py."""

from __future__ import annotations

import json
import tempfile
from pathlib import Path

import pytest

# ---------------------------------------------------------------------------
# arena.py tests
# ---------------------------------------------------------------------------
from backend.app.evaluator.arena import (
    PairComparison,
    ArenaConfig,
    BradleyTerryModel,
    generate_pairs,
    compute_elo,
    arena_report,
)


class TestGeneratePairs:
    """Test pairwise comparison generation."""

    def test_basic_generation(self):
        pairs = generate_pairs(
            models=["a", "b", "c"],
            tasks=["t1", "t2"],
            n_comparisons=10,
            seed=42,
        )
        assert len(pairs) == 10
        for p in pairs:
            assert p["model_a"] != p["model_b"]
            assert p["task_id"] in ["t1", "t2"]

    def test_balanced_coverage(self):
        pairs = generate_pairs(
            models=["a", "b", "c", "d"],
            tasks=["t1"],
            n_comparisons=20,
            seed=42,
        )
        model_count = {}
        for p in pairs:
            model_count[p["model_a"]] = model_count.get(p["model_a"], 0) + 1
            model_count[p["model_b"]] = model_count.get(p["model_b"], 0) + 1
        # Each model should appear at least a few times
        for m in ["a", "b", "c", "d"]:
            assert model_count.get(m, 0) > 0

    def test_reproducibility(self):
        pairs1 = generate_pairs(models=["a", "b", "c"], tasks=["t"], n_comparisons=5, seed=123)
        pairs2 = generate_pairs(models=["a", "b", "c"], tasks=["t"], n_comparisons=5, seed=123)
        assert pairs1 == pairs2

    def test_default_config(self):
        config = ArenaConfig()
        assert len(config.models) == 7
        assert len(config.tasks) == 10
        assert config.n_experts == 3


class TestBradleyTerry:
    """Test Bradley-Terry model fitting."""

    def _make_comparisons(self):
        """Create synthetic comparison data."""
        return [
            PairComparison(task_id="t1", model_a="opus", model_b="haiku", winner="opus", expert_id="E1"),
            PairComparison(task_id="t2", model_a="opus", model_b="haiku", winner="opus", expert_id="E1"),
            PairComparison(task_id="t3", model_a="opus", model_b="haiku", winner="opus", expert_id="E2"),
            PairComparison(task_id="t4", model_a="sonnet", model_b="haiku", winner="sonnet", expert_id="E1"),
            PairComparison(task_id="t5", model_a="sonnet", model_b="haiku", winner="sonnet", expert_id="E2"),
            PairComparison(task_id="t6", model_a="opus", model_b="sonnet", winner="opus", expert_id="E1"),
            PairComparison(task_id="t7", model_a="opus", model_b="sonnet", winner="opus", expert_id="E2"),
            PairComparison(task_id="t8", model_a="opus", model_b="sonnet", winner="tie", expert_id="E3"),
        ]

    def test_fit(self):
        comparisons = self._make_comparisons()
        bt = BradleyTerryModel(model_names=["opus", "sonnet", "haiku"])
        bt.fit(comparisons)
        assert bt.fitted
        assert bt.n_iterations > 0

    def test_ranking_order(self):
        comparisons = self._make_comparisons()
        bt = BradleyTerryModel(model_names=["opus", "sonnet", "haiku"])
        bt.fit(comparisons)
        ranking = bt.ranking()
        # Opus should rank highest (won most)
        assert ranking[0][0] == "opus"

    def test_prob_i_beats_j(self):
        comparisons = self._make_comparisons()
        bt = BradleyTerryModel(model_names=["opus", "sonnet", "haiku"])
        bt.fit(comparisons)
        p = bt.prob_i_beats_j("opus", "haiku")
        assert p > 0.5  # opus should be favored over haiku

    def test_tie_handling(self):
        # All ties -> equal strength
        comparisons = [
            PairComparison(task_id="t1", model_a="a", model_b="b", winner="tie", expert_id="E1"),
            PairComparison(task_id="t2", model_a="a", model_b="b", winner="tie", expert_id="E2"),
        ]
        bt = BradleyTerryModel(model_names=["a", "b"])
        bt.fit(comparisons)
        # With all ties, strengths should be approximately equal
        assert abs(bt.gamma["a"] - bt.gamma["b"]) < 0.01


class TestElo:
    """Test Elo rating computation."""

    def test_basic_elo(self):
        comparisons = [
            PairComparison(task_id="t1", model_a="a", model_b="b", winner="a", expert_id="E1"),
            PairComparison(task_id="t2", model_a="a", model_b="b", winner="a", expert_id="E1"),
        ]
        elo = compute_elo(comparisons)
        assert elo["a"] > elo["b"]
        assert elo["a"] > 1000  # a won both, should be above initial
        assert elo["b"] < 1000

    def test_tie_in_elo(self):
        comparisons = [
            PairComparison(task_id="t1", model_a="a", model_b="b", winner="tie", expert_id="E1"),
        ]
        elo = compute_elo(comparisons)
        # Tie with equal initial ratings should stay close to 1000
        assert abs(elo["a"] - elo["b"]) < 5


class TestArenaReport:
    """Test report generation."""

    def test_report_generation(self):
        comparisons = [
            PairComparison(task_id="t1", model_a="a", model_b="b", winner="a", expert_id="E1"),
        ]
        bt = BradleyTerryModel(model_names=["a", "b"])
        bt.gamma = {"a": 2.0, "b": 0.5}
        bt.fitted = True
        elo = {"a": 1025.0, "b": 975.0}
        report = arena_report(comparisons, bt, elo)
        assert "Bradley-Terry" in report
        assert "Elo" in report
        assert "a" in report

    def test_json_output(self):
        comparisons = [
            PairComparison(task_id="t1", model_a="a", model_b="b", winner="a", expert_id="E1"),
        ]
        bt = BradleyTerryModel(model_names=["a", "b"])
        bt.gamma = {"a": 1.5, "b": 0.67}
        bt.fitted = True
        elo = {"a": 1010.0, "b": 990.0}

        with tempfile.NamedTemporaryFile(suffix=".json", delete=False, mode="w") as f:
            out_path = Path(f.name)

        report = arena_report(comparisons, bt, elo, output_path=out_path)
        data = json.loads(out_path.read_text(encoding="utf-8"))
        assert "bradley_terry" in data
        assert "elo" in data
        assert data["n_comparisons"] == 1

        # Clean up
        out_path.unlink(missing_ok=True)


# ---------------------------------------------------------------------------
# expert_form.py tests
# ---------------------------------------------------------------------------
from backend.app.evaluator.expert_form import (
    ExpertRating,
    ExpertForm,
    RUBRIC_CRITERIA,
)


class TestExpertRating:
    """Test individual expert ratings."""

    def test_total_and_mean(self):
        r = ExpertRating(
            expert_id="E1",
            model_id="opus",
            task_id="test_for_5mcq",
            methodological=4,
            difficulty=3,
            clarity=5,
            language=4,
            readiness=4,
        )
        assert r.total == 20
        assert r.mean == 4.0

    def test_validate_valid(self):
        r = ExpertRating(
            expert_id="E1", model_id="opus", task_id="t1",
            methodological=3, difficulty=3, clarity=3, language=3, readiness=3,
        )
        assert r.validate() == []

    def test_validate_invalid(self):
        r = ExpertRating(
            expert_id="E1", model_id="opus", task_id="t1",
            methodological=0, difficulty=3, clarity=3, language=3, readiness=6,
        )
        errors = r.validate()
        assert len(errors) == 2

    def test_rubric_criteria(self):
        assert len(RUBRIC_CRITERIA) == 5
        for key, val in RUBRIC_CRITERIA.items():
            assert "label_uk" in val
            assert "descriptors" in val
            assert len(val["descriptors"]) == 5


class TestExpertForm:
    """Test expert form aggregation."""

    def test_add_and_model_means(self):
        form = ExpertForm()
        form.add(ExpertRating("E1", "opus", "t1", 4, 3, 5, 4, 4))
        form.add(ExpertRating("E2", "opus", "t1", 5, 4, 4, 5, 5))
        form.add(ExpertRating("E1", "haiku", "t1", 3, 3, 3, 3, 3))

        means = form.model_means()
        assert "opus" in means
        assert "haiku" in means
        assert means["opus"]["methodological"] == 4.5
        assert means["haiku"]["methodological"] == 3.0

    def test_inter_rater_agreement(self):
        form = ExpertForm()
        # Two experts agree perfectly on one task-model
        form.add(ExpertRating("E1", "opus", "t1", 4, 3, 5, 4, 4))
        form.add(ExpertRating("E2", "opus", "t1", 4, 3, 5, 4, 4))
        agreement = form.inter_rater_agreement()
        assert agreement["mean_abs_diff"] == 0.0

    def test_inter_rater_disagreement(self):
        form = ExpertForm()
        form.add(ExpertRating("E1", "opus", "t1", 5, 5, 5, 5, 5))
        form.add(ExpertRating("E2", "opus", "t1", 1, 1, 1, 1, 1))
        agreement = form.inter_rater_agreement()
        assert agreement["mean_abs_diff"] == 20.0

    def test_invalid_rating_raises(self):
        form = ExpertForm()
        with pytest.raises(ValueError):
            form.add(ExpertRating("E1", "opus", "t1", 0, 3, 3, 3, 3))
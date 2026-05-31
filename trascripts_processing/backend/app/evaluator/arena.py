"""Arena-style pairwise comparison with Bradley-Terry / Elo aggregation.

Design follows Chiang et al. (2024) Chatbot Arena methodology, adapted for
Ukrainian-language educational tasks. Each pairwise comparison presents two
model outputs (blind, randomised) to an expert who selects the preferred
output or declares a tie. Aggregated preferences feed into a Bradley-Terry
model to produce a ranking.

For the pilot proxy analysis (section 3.3 of the thesis), we use inter-model
Jaccard agreement from round-1 thematic coding as a *proxy* for expert
preferences — not a replacement.

Structure:
  - Pair generation: controlled random sampling ensuring balanced coverage
  - Preference collection: structured form (model_a, model_b, winner, task_id)
  - Bradley-Terry fitting: maximum-likelihood estimation of model strengths
  - Elo computation: alternative rating system for comparison
  - Report generation: LaTeX tables + JSON for downstream consumption

Tested by ``tests/test_arena.py``.
"""

from __future__ import annotations

import json
import random
from collections import Counter
from dataclasses import dataclass, field, asdict
from itertools import combinations
from pathlib import Path
from typing import Optional


@dataclass
class PairComparison:
    """Single pairwise comparison result."""
    task_id: str
    model_a: str
    model_b: str
    winner: str  # model_a, model_b, or "tie"
    expert_id: str


@dataclass
class ArenaConfig:
    """Configuration for an arena evaluation run."""
    models: list[str] = field(default_factory=lambda: [
        "claude/opus-4.7",
        "claude/sonnet-4.6",
        "claude/haiku-4.5",
        "ollama/qwen3-coder-next",
        "ollama/minimax-m2.7",
        "ollama/gemma4:31b-cloud",
        "openrouter/gpt-oss-120b",
    ])
    tasks: list[str] = field(default_factory=lambda: [
        "test_for_5mcq",
        "test_for_3open",
        "test_for_2code",
        "lesson_plan_8class",
        "lesson_plan_10class",
        "lesson_plan_11class",
        "verify_authorship_bank",
        "code_examples_scratch",
        "summary_aggregation",
        "i18n_translation",
    ])
    n_experts: int = 3
    comparisons_per_expert: int = 20
    seed: int = 42


@dataclass
class BradleyTerryModel:
    """Bradley-Terry model for pairwise comparison ranking.

    Each model i has a strength parameter γ_i such that:
      P(i beats j) = γ_i / (γ_i + γ_j)

    We fit via iterative maximum-likelihood estimation.
    """
    model_names: list[str]
    gamma: dict[str, float] = field(default_factory=dict)
    fitted: bool = False
    n_iterations: int = 0

    def fit(self, comparisons: list[PairComparison], max_iter: int = 100, tol: float = 1e-6) -> "BradleyTerryModel":
        """Fit Bradley-Terry model via iterative MLE (Hunter 2004)."""
        # Initialise all γ to 1.0
        for name in self.model_names:
            self.gamma[name] = 1.0

        # Count wins
        wins = Counter()
        matchups = Counter()
        for c in comparisons:
            if c.winner == "tie":
                # Split tie: 0.5 win for each
                matchups[(c.model_a, c.model_b)] += 1
                matchups[(c.model_b, c.model_a)] += 1
                wins[c.model_a] += 0.5
                wins[c.model_b] += 0.5
            elif c.winner == c.model_a:
                wins[c.model_a] += 1
                matchups[(c.model_a, c.model_b)] += 1
                matchups[(c.model_b, c.model_a)] += 1
            elif c.winner == c.model_b:
                wins[c.model_b] += 1
                matchups[(c.model_a, c.model_b)] += 1
                matchups[(c.model_b, c.model_a)] += 1

        # Iterative MLE
        for iteration in range(max_iter):
            old_gamma = dict(self.gamma)
            for name in self.model_names:
                w_i = wins.get(name, 0)
                denominator = 0.0
                for other in self.model_names:
                    if other == name:
                        continue
                    n_ij = matchups.get((name, other), 0)
                    if n_ij > 0:
                        denominator += n_ij / (old_gamma[name] + old_gamma[other])
                    # also count matchups where other faced name
                    n_ji = matchups.get((other, name), 0)
                    if n_ji > 0:
                        denominator += n_ji / (old_gamma[name] + old_gamma[other])

                if denominator > 0:
                    self.gamma[name] = w_i / denominator
                else:
                    self.gamma[name] = 0.001  # avoid zero

            # Normalise so that product = 1
            product = 1.0
            for v in self.gamma.values():
                product *= max(v, 1e-10)
            norm = product ** (1.0 / len(self.model_names))
            for name in self.model_names:
                self.gamma[name] /= norm

            # Check convergence
            max_diff = max(abs(self.gamma[n] - old_gamma[n]) for n in self.model_names)
            self.n_iterations = iteration + 1
            if max_diff < tol:
                break

        self.fitted = True
        return self

    def prob_i_beats_j(self, model_i: str, model_j: str) -> float:
        """P(i beats j) under the fitted model."""
        gi = self.gamma.get(model_i, 1.0)
        gj = self.gamma.get(model_j, 1.0)
        return gi / (gi + gj)

    def ranking(self) -> list[tuple[str, float]]:
        """Return models ranked by strength (descending)."""
        return sorted(self.gamma.items(), key=lambda x: x[1], reverse=True)


def generate_pairs(
    models: list[str],
    tasks: list[str],
    n_comparisons: int = 20,
    seed: int = 42,
) -> list[dict]:
    """Generate a randomised set of pairwise comparison tasks.

    Ensures each model appears roughly the same number of times.
    """
    rng = random.Random(seed)
    all_pairs = list(combinations(models, 2))

    # Build comparison list with balanced model coverage
    comparisons = []
    model_count = Counter()

    for _ in range(n_comparisons):
        # Select pair with lowest total appearances so far
        candidates = []
        for a, b in all_pairs:
            score = model_count[a] + model_count[b]
            candidates.append((score, a, b))

        # Sort by count (prefer less-seen models), break ties randomly
        candidates.sort(key=lambda x: (x[0], rng.random()))
        _, model_a, model_b = candidates[0]

        # Randomise presentation order
        if rng.random() < 0.5:
            model_a, model_b = model_b, model_a

        # Pick a task
        task = rng.choice(tasks)

        comparisons.append({
            "model_a": model_a,
            "model_b": model_b,
            "task_id": task,
        })
        model_count[model_a] += 1
        model_count[model_b] += 1

    return comparisons


def compute_elo(
    comparisons: list[PairComparison],
    k: float = 32.0,
    initial_elo: float = 1000.0,
) -> dict[str, float]:
    """Compute Elo ratings from pairwise comparisons.

    Standard Elo formula with K=32 and initial rating 1000.
    Ties award half the expected gain.
    """
    elo = {name: initial_elo for name in set(
        c.model_a for c in comparisons
    ) | set(c.model_b for c in comparisons
    )}

    for c in comparisons:
        ra = elo[c.model_a]
        rb = elo[c.model_b]

        # Expected scores
        ea = 1.0 / (1.0 + 10 ** ((rb - ra) / 400))
        eb = 1.0 - ea

        if c.winner == c.model_a:
            sa, sb = 1.0, 0.0
        elif c.winner == c.model_b:
            sa, sb = 0.0, 1.0
        else:  # tie
            sa, sb = 0.5, 0.5

        elo[c.model_a] = ra + k * (sa - ea)
        elo[c.model_b] = rb + k * (sb - eb)

    return dict(sorted(elo.items(), key=lambda x: x[1], reverse=True))


def arena_report(
    comparisons: list[PairComparison],
    bt_model: BradleyTerryModel,
    elo_ratings: dict[str, float],
    output_path: Optional[Path] = None,
) -> str:
    """Generate a human-readable arena report.

    Returns report as string. If output_path is given, also writes JSON.
    """
    lines = ["=" * 60, "ARENA EVALUATION REPORT", "=" * 60, ""]

    # Bradley-Terry ranking
    lines.append("Bradley-Terry Ranking:")
    for i, (name, gamma) in enumerate(bt_model.ranking(), 1):
        lines.append(f"  {i}. {name:30s} γ = {gamma:.4f}")
    lines.append("")

    # Elo ranking
    lines.append("Elo Ranking (K=32, initial=1000):")
    for i, (name, rating) in enumerate(elo_ratings.items(), 1):
        lines.append(f"  {i}. {name:30s} Elo = {rating:.1f}")
    lines.append("")

    # Pairwise win matrix
    models = sorted(set(c.model_a for c in comparisons) | set(c.model_b for c in comparisons))
    win_matrix: dict[tuple[str, str], int] = Counter()
    for c in comparisons:
        if c.winner != "tie":
            win_matrix[(c.winner, c.model_a if c.winner == c.model_b and c.model_b != c.winner else c.model_b)] += 1

    lines.append(f"Total comparisons: {len(comparisons)}")
    ties = sum(1 for c in comparisons if c.winner == "tie")
    lines.append(f"Ties: {ties} ({ties/max(len(comparisons),1)*100:.1f}%)")
    lines.append("")

    report = "\n".join(lines)

    if output_path is not None:
        data = {
            "bradley_terry": dict(bt_model.ranking()),
            "elo": elo_ratings,
            "n_comparisons": len(comparisons),
            "n_ties": ties,
            "comparisons": [asdict(c) for c in comparisons],
        }
        output_path.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")

    return report
"""Expert evaluation form (5-point rubric) for absolute assessment of generated materials.

Used alongside arena pairwise comparison (arena.py). Each expert rates
generated material on 5 criteria:

  1. Методичність (methodological quality)
  2. Рівень складності (difficulty level appropriateness)
  3. Зрозумілість (clarity / comprehensibility)
  4. Мова (Ukrainian language quality)
  5. Готовність (readiness for classroom use)

Each criterion is scored 1–5 with descriptors provided in the rubric.

Tested by ``tests/test_arena.py``.
"""

from __future__ import annotations

from dataclasses import dataclass, field, asdict
from typing import Optional


RUBRIC_CRITERIA = {
    "methodological": {
        "label_uk": "Методичність",
        "label_en": "Methodological quality",
        "descriptors": {
            1: "Повне невідповідність програмі; хаотична структура",
            2: "Елементи методичної структури присутні, але фрагментовано",
            3: "Задовільна відповідність програмі; логіка простежується",
            4: "Добра відповідність; чітка послідовність етапів уроку",
            5: "Відмінна відповідність; етапи логічно пов'язані, враховано різні рівні",
        },
    },
    "difficulty": {
        "label_uk": "Рівень складності",
        "label_en": "Difficulty level appropriateness",
        "descriptors": {
            1: "Повне невідповідність віковій групі",
            2: "Занадто простий або занадто складний для вказаного класу",
            3: "Загалом відповідає, з окремими невідповідностями",
            4: "Добре підібрано для вказаного класу",
            5: "Ідеально підібрано; передбачено диференціацію",
        },
    },
    "clarity": {
        "label_uk": "Зрозумілість",
        "label_en": "Clarity / comprehensibility",
        "descriptors": {
            1: "Нерозбірливо; учень не зрозуміє без вчителя",
            2: "Суперечливі формулювання; потребує значного редагування",
            3: "Зрозуміло в цілому; окремі формулювання потребують уточнення",
            4: "Чіткі формулювання; мінімальні правки",
            5: "Бездоганно; готове до використання без змін",
        },
    },
    "language": {
        "label_uk": "Мова",
        "label_en": "Ukrainian language quality",
        "descriptors": {
            1: "Багато граматичних і стилістичних помилок",
            2: "Помилки присутні, але не заважають розумінню",
            3: "Загалом коректно; поодинокі стилістичні недоліки",
            4: "Добра українська мова; мінімальні зауваження",
            5: "Зразкова українська наукова мова",
        },
    },
    "readiness": {
        "label_uk": "Готовність",
        "label_en": "Readiness for classroom use",
        "descriptors": {
            1: "Непридатне; потрібно переписати повністю",
            2: "Потрібна значна переробка (>50% контенту)",
            3: "Потрібна moderate переробка (20–50% контенту)",
            4: "Потрібні дрібні правки (<20% контенту)",
            5: "Готове; можна використовувати негайно",
        },
    },
}


@dataclass
class ExpertRating:
    """Single expert rating of one model output on one task."""
    expert_id: str
    model_id: str
    task_id: str
    methodological: int = 0  # 1-5
    difficulty: int = 0  # 1-5
    clarity: int = 0  # 1-5
    language: int = 0  # 1-5
    readiness: int = 0  # 1-5

    @property
    def total(self) -> float:
        """Total score (0–25)."""
        return (
            self.methodological
            + self.difficulty
            + self.clarity
            + self.language
            + self.readiness
        )

    @property
    def mean(self) -> float:
        """Mean score across 5 criteria."""
        return self.total / 5.0

    def validate(self) -> list[str]:
        """Return list of validation errors."""
        errors = []
        for criterion in ["methodological", "difficulty", "clarity", "language", "readiness"]:
            val = getattr(self, criterion)
            if not (1 <= val <= 5):
                errors.append(f"{criterion}={val} (must be 1-5)")
        return errors


@dataclass
class ExpertForm:
    """Collection of ratings from multiple experts on multiple model outputs."""
    ratings: list[ExpertRating] = field(default_factory=list)

    def add(self, rating: ExpertRating) -> None:
        errors = rating.validate()
        if errors:
            raise ValueError(f"Invalid rating: {', '.join(errors)}")
        self.ratings.append(rating)

    def model_means(self) -> dict[str, dict[str, float]]:
        """Mean scores per model across all experts and tasks."""
        from collections import defaultdict
        model_scores: dict[str, list[ExpertRating]] = defaultdict(list)
        for r in self.ratings:
            model_scores[r.model_id].append(r)

        result = {}
        for model, ratings in model_scores.items():
            n = len(ratings)
            result[model] = {
                "methodological": sum(r.methodological for r in ratings) / n,
                "difficulty": sum(r.difficulty for r in ratings) / n,
                "clarity": sum(r.clarity for r in ratings) / n,
                "language": sum(r.language for r in ratings) / n,
                "readiness": sum(r.readiness for r in ratings) / n,
                "total_mean": sum(r.total for r in ratings) / n / 5.0,
            }
        return result

    def inter_rater_agreement(self) -> dict[str, float]:
        """Simple inter-rater agreement: mean pairwise absolute difference."""
        from collections import defaultdict
        from itertools import combinations

        task_model_ratings: dict[tuple, list[float]] = defaultdict(list)
        for r in self.ratings:
            task_model_ratings[(r.task_id, r.model_id)].append(r.total)

        diffs = []
        for key, scores in task_model_ratings.items():
            if len(scores) >= 2:
                for a, b in combinations(scores, 2):
                    diffs.append(abs(a - b))

        if not diffs:
            return {"mean_abs_diff": 0.0, "n_pairs": 0}

        return {
            "mean_abs_diff": sum(diffs) / len(diffs),
            "n_pairs": len(diffs),
        }
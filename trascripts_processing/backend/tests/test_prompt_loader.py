"""Tests for the YAML prompt loader."""

from __future__ import annotations

import pytest

from app.modules.prompt_loader import load_template


def test_load_summarize_template():
    tpl = load_template("summarize_lesson")
    assert tpl.name == "summarize_lesson"
    assert "uk" in tpl.languages
    assert "topic" in tpl.variables
    assert "grade_level" in tpl.variables
    assert "source" in tpl.variables


def test_render_substitutes_variables():
    tpl = load_template("summarize_lesson")
    rendered = tpl.render(
        language="uk",
        topic="Цикл for у Python",
        grade_level="7",
        source="Цикл for виконує блок коду задану кількість разів...",
    )
    assert "Цикл for у Python" in rendered.user
    assert "7" in rendered.user
    # System preamble does not contain user vars but does contain the grade level
    assert "7" in rendered.system


def test_render_rejects_unknown_language():
    tpl = load_template("summarize_lesson")
    with pytest.raises(KeyError):
        tpl.render(language="ja", topic="x", grade_level="y", source="z")


def test_render_rejects_missing_variables():
    tpl = load_template("summarize_lesson")
    with pytest.raises(ValueError, match="missing variables"):
        tpl.render(language="uk", topic="x")

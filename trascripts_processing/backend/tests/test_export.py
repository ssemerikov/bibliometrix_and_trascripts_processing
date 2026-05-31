"""Tests for the format-export module (Markdown / HTML / Anki CSV)."""

from __future__ import annotations

import pytest

from app.modules.export import export_material


@pytest.mark.asyncio
async def test_export_markdown_passthrough_with_title():
    out = await export_material(
        content="Це навчальний текст.\n\n- пункт А",
        fmt="markdown",
        title="Тема уроку",
    )
    text = out.decode("utf-8")
    assert text.startswith("# Тема уроку")
    assert "Це навчальний текст." in text
    assert "- пункт А" in text


@pytest.mark.asyncio
async def test_export_markdown_preserves_existing_h1():
    out = await export_material(
        content="# Власний заголовок\n\nТекст",
        fmt="markdown",
        title="Default",
    )
    text = out.decode("utf-8")
    # Should NOT prepend an extra '# Default' heading when one is present.
    assert text.count("# ") == 1
    assert text.startswith("# Власний заголовок")


@pytest.mark.asyncio
async def test_export_html_wraps_body_and_escapes_html():
    out = await export_material(
        content="<script>alert('xss')</script>\nплейн-текст",
        fmt="html",
        title="Тема",
    )
    text = out.decode("utf-8")
    assert text.startswith("<!doctype html>")
    assert "<title>Тема</title>" in text
    assert "<h1>Тема</h1>" in text
    # Raw <script> must be escaped, not emitted as live HTML.
    assert "<script>" not in text
    assert "&lt;script&gt;" in text


@pytest.mark.asyncio
async def test_export_anki_emits_tsv_one_card_per_content_line():
    out = await export_material(
        content="# Заголовок (буде пропущено)\nперший факт\nдругий факт",
        fmt="anki",
        title="Тема",
    )
    text = out.decode("utf-8")
    lines = [line for line in text.splitlines() if line]
    assert len(lines) == 2  # heading skipped
    for line in lines:
        assert "\t" in line
        assert line.startswith("Тема — ")


@pytest.mark.asyncio
async def test_export_rejects_unknown_format():
    with pytest.raises(ValueError, match="Unsupported export format"):
        await export_material(content="x", fmt="docx", title="t")

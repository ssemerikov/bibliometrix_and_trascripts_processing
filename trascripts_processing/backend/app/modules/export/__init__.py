"""Export module — MVP set of three formats (Markdown, HTML, Anki CSV).

This module is intentionally LLM-free: it converts already-generated content
into one of three teacher-friendly downloadable formats. DOCX (python-docx)
and PDF (WeasyPrint) are deliberately deferred to post-MVP because they
require heavyweight system dependencies (cairo, pango) that the deployment
target may not provide.

Supported formats
-----------------
* ``markdown``: returns the content as-is encoded in UTF-8 bytes (passthrough
  with a single H1 title line prepended if not already present);
* ``html``: wraps the Markdown body in a minimal HTML5 template (no
  Markdown-to-HTML rendering; the body is escaped so the file is valid even
  if the caller passes plain text);
* ``anki``: emits a tab-separated CSV importable by Anki — each non-empty
  line of the body becomes a card with the title as the deck/front prefix.

Returns ``bytes`` (UTF-8) so callers can write to disk or stream over HTTP.
"""

from __future__ import annotations

import csv
import html
import io

_SUPPORTED_FORMATS: tuple[str, ...] = ("markdown", "html", "anki")


def _ensure_title(content: str, title: str) -> str:
    body = content.strip()
    if body.startswith("# "):
        return body + "\n"
    return f"# {title}\n\n{body}\n"


def _render_markdown(content: str, title: str) -> bytes:
    return _ensure_title(content, title).encode("utf-8")


def _render_html(content: str, title: str) -> bytes:
    escaped = html.escape(content.strip())
    escaped_title = html.escape(title)
    document = (
        "<!doctype html>\n"
        '<html lang="uk">\n'
        "<head>\n"
        '<meta charset="utf-8">\n'
        f"<title>{escaped_title}</title>\n"
        "<style>body{font-family:sans-serif;max-width:760px;margin:2em auto;padding:0 1em;line-height:1.5}</style>\n"
        "</head>\n"
        "<body>\n"
        f"<h1>{escaped_title}</h1>\n"
        f"<pre>{escaped}</pre>\n"
        "</body>\n"
        "</html>\n"
    )
    return document.encode("utf-8")


def _render_anki(content: str, title: str) -> bytes:
    """Render each non-empty content line as a tab-separated Anki card.

    The Anki desktop importer accepts TSV with two fields (front, back) per
    line; we set ``front`` to ``"{title} — {first_chunk}"`` and ``back`` to the
    full line. Lines starting with ``#`` are treated as headings and skipped
    (they would otherwise produce empty cards).
    """
    buf = io.StringIO()
    writer = csv.writer(buf, delimiter="\t", lineterminator="\n")
    for raw_line in content.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        front_preview = line[:80]
        writer.writerow([f"{title} — {front_preview}", line])
    return buf.getvalue().encode("utf-8")


async def export_material(
    content: str,
    fmt: str,
    title: str = "Навчальний матеріал",
) -> bytes:
    """Render ``content`` in the requested ``fmt`` and return UTF-8 bytes.

    Parameters
    ----------
    content:
        The body to export (Markdown or plain text).
    fmt:
        One of ``"markdown"``, ``"html"``, ``"anki"``.
    title:
        Optional title; defaults to a Ukrainian default suitable for the
        teacher-facing UI.
    """
    fmt_normalised = fmt.strip().lower()
    if fmt_normalised not in _SUPPORTED_FORMATS:
        raise ValueError(
            f"Unsupported export format {fmt!r}. "
            f"Supported: {', '.join(_SUPPORTED_FORMATS)}"
        )
    if fmt_normalised == "markdown":
        return _render_markdown(content, title)
    if fmt_normalised == "html":
        return _render_html(content, title)
    return _render_anki(content, title)

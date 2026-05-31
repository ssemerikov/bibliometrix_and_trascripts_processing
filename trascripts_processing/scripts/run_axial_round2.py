#!/usr/bin/env python3
"""Round-2 axial coding over the merged round-1 output.

Usage:
    # Default: combine all round-1 model outputs and synthesise a codebook
    # using the configured DEFAULT_PROVIDER.
    python scripts/run_axial_round2.py

    # Restrict to specific round-1 source files:
    python scripts/run_axial_round2.py \
        --source data/coding/coding_round1_openrouter_minimax*.json \
        --source data/coding/coding_round1_openrouter_openai_gpt-oss-20b_free.json

    # Override synthesising model:
    python scripts/run_axial_round2.py --provider openrouter --model "minimax/minimax-m2.5:free"

Output:
    data/coding/codebook_round2_<provider>_<model>.json
        — Codebook (categories[name, description, codes, informants, representative_quotes])
    data/coding/codebook_round2_meta_<provider>_<model>.json
        — GenerationResult metadata for the synth call
"""

from __future__ import annotations

import argparse
import asyncio
import glob
import json
import sys
from dataclasses import asdict
from pathlib import Path
from typing import get_args

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.core.config import ProviderName, get_settings  # noqa: E402
from app.core.llm.factory import make_provider  # noqa: E402
from app.modules.code_interview.axial import axial_synthesize  # noqa: E402

CODING_DIR = ROOT / "data" / "coding"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--provider",
        choices=list(get_args(ProviderName)),
        default=None,
        help="LLM provider (default: from .env DEFAULT_PROVIDER)",
    )
    parser.add_argument(
        "--model",
        default=None,
        help="Specific model id for synthesis (default: provider's default)",
    )
    parser.add_argument(
        "--source",
        action="append",
        default=None,
        help="Glob or file path for round-1 source(s); may be passed multiple times",
    )
    parser.add_argument(
        "--num-categories",
        type=int,
        default=10,
        help="Target number of axial categories (default: 10)",
    )
    parser.add_argument(
        "--output-prefix",
        default="codebook_round2",
        help="Output filename prefix (default: codebook_round2)",
    )
    return parser.parse_args()


def discover_round1_sources(globs: list[str] | None) -> list[Path]:
    """Resolve globs to round-1 result files (skip meta files)."""
    if not globs:
        globs = [str(CODING_DIR / "coding_round1_*.json")]
    paths: set[Path] = set()
    for pattern in globs:
        for hit in glob.glob(pattern):
            p = Path(hit)
            if p.is_file() and "_meta_" not in p.name:
                paths.add(p)
    return sorted(paths)


def load_and_merge(paths: list[Path]) -> tuple[list[dict], dict[str, list[str]]]:
    """Load all coding result files and return a flat list + per-informant source map."""
    merged: list[dict] = []
    sources: dict[str, list[str]] = {}
    for p in paths:
        try:
            payload = json.loads(p.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            print(f"[warn] skipping malformed {p.name}: {exc}", file=sys.stderr)
            continue
        if not isinstance(payload, list):
            print(f"[warn] skipping non-list {p.name}", file=sys.stderr)
            continue
        for result in payload:
            informant_id = result.get("informant_id", "?")
            sources.setdefault(informant_id, []).append(p.stem)
            merged.append(result)
    return merged, sources


async def main_async() -> int:
    args = parse_args()
    settings = get_settings()
    provider_name: ProviderName = args.provider or settings.default_provider

    paths = discover_round1_sources(args.source)
    if not paths:
        print("[error] no round-1 source files found", file=sys.stderr)
        return 1

    merged, sources = load_and_merge(paths)
    total_codes = sum(len(r.get("codes", [])) for r in merged)
    informants_seen = sorted({r.get("informant_id") for r in merged})

    print(f"[info] Round-1 sources: {len(paths)}")
    for p in paths:
        print(f"        - {p.name}")
    print(f"[info] Combined records: {len(merged)} (≈{total_codes} codes across {len(informants_seen)} informants)")
    print(f"[info] Informants present: {', '.join(informants_seen)}")

    try:
        provider = make_provider(provider_name, settings)
    except ValueError as exc:
        print(f"[error] Cannot construct provider {provider_name!r}: {exc}", file=sys.stderr)
        return 2

    model_label = args.model or "default"
    sanitized_model = model_label.replace("/", "_").replace(":", "_")
    out_path = CODING_DIR / f"{args.output_prefix}_{provider_name}_{sanitized_model}.json"
    meta_path = CODING_DIR / f"{args.output_prefix}_meta_{provider_name}_{sanitized_model}.json"

    print(f"[info] Synth provider: {provider_name}; model: {model_label}")
    print(f"[info] Output:         {out_path}")
    print(f"[run]  Synthesising {args.num_categories} categories from {total_codes} codes...", flush=True)

    try:
        codebook, raw = await axial_synthesize(
            round1_results=merged,
            provider=provider,
            model=args.model,
            num_categories=args.num_categories,
        )
    finally:
        await provider.aclose()

    out = {
        "categories": [c.model_dump() for c in codebook.categories],
        "source_files": [p.name for p in paths],
        "informant_source_map": sources,
        "synth_model": raw.model,
        "synth_provider": raw.provider,
    }
    meta = asdict(raw)
    meta.pop("raw", None)

    out_path.write_text(json.dumps(out, ensure_ascii=False, indent=2), encoding="utf-8")
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")

    print(
        f"[done] {len(codebook.categories)} categories "
        f"({raw.latency_ms} ms, {raw.total_tokens or '?'} tokens)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main_async()))

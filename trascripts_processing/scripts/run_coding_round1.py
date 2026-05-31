#!/usr/bin/env python3
"""Run open-coding round 1 over all 7 cleaned transcripts.

Usage:
    # default provider from .env, default model:
    python scripts/run_coding_round1.py

    # specific provider + model:
    python scripts/run_coding_round1.py --provider anthropic --model claude-sonnet-4-6

    # only one informant (for testing):
    python scripts/run_coding_round1.py --informant T1

Output:
    qualifying_work/service/data/coding/coding_round1_<provider>_<model>.json
        — array of CodingResult objects (one per informant)
    qualifying_work/service/data/coding/coding_round1_meta_<provider>_<model>.json
        — list of GenerationResult metadata (model, latency, tokens)
        for cost / reproducibility audit

The default-provider mode is gated on having credentials in .env; if missing,
the script prints a hint and exits with code 2.
"""

from __future__ import annotations

import argparse
import asyncio
import json
import os
import sys
from dataclasses import asdict
from pathlib import Path
from typing import get_args

# Allow running as a top-level script via PYTHONPATH side-effect.
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.core.config import ProviderName, get_settings  # noqa: E402
from app.core.llm import LLMProvider  # noqa: E402
from app.core.llm.factory import make_provider  # noqa: E402
from app.modules.code_interview import CodingRun, code_transcript  # noqa: E402

# Brief profiles (from interview transcripts and encoding.txt).
INFORMANT_BRIEFS = {
    "T1": "учитель інформатики 1 рік досвіду; активно генерує тести через ChatGPT, проблематика домашніх завдань.",
    "T2": "професор, 30 років викладання інформатики/програмування; філософське ставлення до ШI як інструменту.",
    "T3": "учитель математики/інформатики, 24 роки в освіті; активний користувач NotebookLM для генерації контенту.",
    "T4": "учитель інформатики 30+ років стажу, 15 років в інформатиці; обмежує використання ШI учнями.",
    "T5": "учитель інформатики 2 роки; молодий, інтегрує ШI, працює з учнями 2-3 класів через Scratch.",
    "T6": "учитель інформатики 2 роки; нейтральна позиція; виявляє ШI за стилістичними маркерами коду.",
    "T7": "учитель інформатики 3 роки; ШI як швидкий довідник, методичний підхід до інтеграції.",
}

CLEAN_DIR = ROOT.parent.parent / "part2" / "interview_transcripts" / "_clean"
OUTPUT_DIR = ROOT / "data" / "coding"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument(
        "--provider",
        choices=list(get_args(ProviderName)),
        default=None,
        help="LLM provider (default: from .env DEFAULT_PROVIDER)",
    )
    parser.add_argument(
        "--model",
        default=None,
        help="Specific model id (default: provider's default from .env)",
    )
    parser.add_argument(
        "--informant",
        choices=list(INFORMANT_BRIEFS),
        default=None,
        help="Only process one informant (for testing); default: all 7",
    )
    parser.add_argument(
        "--output-prefix",
        default="coding_round1",
        help="Output filename prefix (default: coding_round1)",
    )
    parser.add_argument(
        "--skip-existing",
        action="store_true",
        help="If output file exists, only run informants missing from it (retry-friendly)",
    )
    return parser.parse_args()


def load_transcript(informant_id: str) -> str:
    path = CLEAN_DIR / f"{informant_id}.txt"
    if not path.exists():
        raise FileNotFoundError(f"Cleaned transcript not found: {path}")
    return path.read_text(encoding="utf-8")


async def run_one(
    informant_id: str, provider: LLMProvider, model: str | None
) -> CodingRun:
    transcript = load_transcript(informant_id)
    return await code_transcript(
        informant_id=informant_id,
        informant_brief=INFORMANT_BRIEFS[informant_id],
        transcript=transcript,
        provider=provider,
        model=model,
    )


async def main_async() -> int:
    args = parse_args()
    settings = get_settings()
    provider_name: ProviderName = args.provider or settings.default_provider

    try:
        provider = make_provider(provider_name, settings)
    except ValueError as exc:
        print(f"[error] Cannot construct provider {provider_name!r}: {exc}", file=sys.stderr)
        print(
            f"        Set the matching API key in .env "
            f"(e.g. {provider_name.upper()}_API_KEY=...)",
            file=sys.stderr,
        )
        return 2

    informants = [args.informant] if args.informant else list(INFORMANT_BRIEFS)
    model_label = args.model or "default"

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    sanitized_model = model_label.replace("/", "_").replace(":", "_")
    out_path = OUTPUT_DIR / f"{args.output_prefix}_{provider_name}_{sanitized_model}.json"
    meta_path = OUTPUT_DIR / f"{args.output_prefix}_meta_{provider_name}_{sanitized_model}.json"

    # Load existing output if --skip-existing is set, so a retry only fills gaps.
    all_codings: list[dict] = []
    all_meta: list[dict] = []
    if args.skip_existing and out_path.exists():
        try:
            all_codings = json.loads(out_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            all_codings = []
        existing = {r.get("informant_id") for r in all_codings}
        informants = [i for i in informants if i not in existing]
        if meta_path.exists():
            try:
                all_meta = [
                    m for m in json.loads(meta_path.read_text(encoding="utf-8"))
                    if m.get("informant_id") not in existing or "error" in m
                ]
            except json.JSONDecodeError:
                all_meta = []
        # Drop prior error records for informants we are about to retry.
        all_meta = [m for m in all_meta if m.get("informant_id") not in informants]

    print(f"[info] Provider: {provider_name}; model: {model_label}")
    print(f"[info] Output:   {out_path}")
    print(f"[info] Meta:     {meta_path}")
    print(f"[info] Informants: {', '.join(informants) if informants else '(none — all done)'}")
    if not informants:
        print("[done] nothing to do")
        await provider.aclose()
        return 0

    try:
        for informant_id in informants:
            print(f"[run]  {informant_id}...", flush=True)
            try:
                run = await run_one(informant_id, provider, args.model)
            except Exception as exc:  # noqa: BLE001 — log + continue
                print(f"[error] {informant_id}: {type(exc).__name__}: {exc}", file=sys.stderr)
                all_meta.append({"informant_id": informant_id, "error": str(exc)})
                continue

            all_codings.append(run.result.model_dump())
            meta = asdict(run.raw)
            # Drop heavyweight `raw` (full provider payload) to keep the meta file small.
            meta.pop("raw", None)
            meta["informant_id"] = informant_id
            all_meta.append(meta)
            print(
                f"       {len(run.result.codes)} codes "
                f"({run.raw.latency_ms} ms, "
                f"{run.raw.total_tokens or '?'} tokens)",
                flush=True,
            )
    finally:
        await provider.aclose()

    out_path.write_text(json.dumps(all_codings, ensure_ascii=False, indent=2), encoding="utf-8")
    meta_path.write_text(json.dumps(all_meta, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[done] Wrote {len(all_codings)} coding result(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main_async()))

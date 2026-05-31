#!/usr/bin/env python3
"""Cross-model summary of coding round 1.

Reads every ``coding_round1_*.json`` + ``coding_round1_meta_*.json`` in
``data/coding/`` and prints a per-model × per-informant table of:
  - codes count (or ERROR/MISSING)
  - latency (ms)
  - tokens (prompt + completion)

Also writes ``data/coding/summary_round1.{json,md}`` for downstream use in
Розділ~2 (Paper B) and Розділ~3.2 (multi-LLM benchmark).
"""

from __future__ import annotations

import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CODING_DIR = ROOT / "data" / "coding"

# Filename pattern: coding_round1_<provider>_<model>.json
_DATA_RE = re.compile(r"^coding_round1_(?P<provider>[^_]+)_(?P<model>.+)\.json$")
_META_RE = re.compile(r"^coding_round1_meta_(?P<provider>[^_]+)_(?P<model>.+)\.json$")

INFORMANTS = ["T1", "T2", "T3", "T4", "T5", "T6", "T7"]


def main() -> int:
    if not CODING_DIR.exists():
        print(f"[error] no coding directory at {CODING_DIR}", file=sys.stderr)
        return 1

    # Discover runs
    runs: dict[tuple[str, str], dict] = defaultdict(dict)
    for p in CODING_DIR.glob("coding_round1_*.json"):
        m = _META_RE.match(p.name) or _DATA_RE.match(p.name)
        if not m:
            continue
        key = (m.group("provider"), m.group("model"))
        kind = "meta" if "_meta_" in p.name else "data"
        runs[key][kind] = p

    if not runs:
        print("[error] no coding_round1_*.json files found", file=sys.stderr)
        return 1

    rows: list[dict] = []
    for (provider, model), files in sorted(runs.items()):
        data = json.loads(files["data"].read_text()) if "data" in files else []
        meta = json.loads(files["meta"].read_text()) if "meta" in files else []
        by_informant = {r["informant_id"]: r for r in data}
        by_informant_meta = {m.get("informant_id", "?"): m for m in meta}

        for informant in INFORMANTS:
            rec = by_informant.get(informant)
            mrec = by_informant_meta.get(informant, {})
            if rec is None and "error" in mrec:
                rows.append(
                    {
                        "provider": provider,
                        "model": model,
                        "informant": informant,
                        "n_codes": None,
                        "latency_ms": None,
                        "prompt_tokens": None,
                        "completion_tokens": None,
                        "status": "error",
                        "error": mrec.get("error"),
                    }
                )
                continue
            if rec is None:
                rows.append(
                    {
                        "provider": provider,
                        "model": model,
                        "informant": informant,
                        "n_codes": None,
                        "latency_ms": None,
                        "prompt_tokens": None,
                        "completion_tokens": None,
                        "status": "missing",
                        "error": None,
                    }
                )
                continue
            rows.append(
                {
                    "provider": provider,
                    "model": model,
                    "informant": informant,
                    "n_codes": len(rec["codes"]),
                    "latency_ms": mrec.get("latency_ms"),
                    "prompt_tokens": mrec.get("prompt_tokens"),
                    "completion_tokens": mrec.get("completion_tokens"),
                    "status": "ok",
                    "error": None,
                }
            )

    # --- per-model aggregates -------------------------------------------------
    per_model: dict[tuple[str, str], dict] = {}
    for r in rows:
        key = (r["provider"], r["model"])
        agg = per_model.setdefault(
            key,
            {
                "ok": 0,
                "error": 0,
                "missing": 0,
                "total_codes": 0,
                "total_latency_ms": 0,
                "total_tokens": 0,
            },
        )
        agg[r["status"]] += 1
        if r["status"] == "ok":
            agg["total_codes"] += r["n_codes"] or 0
            agg["total_latency_ms"] += r["latency_ms"] or 0
            pt = r["prompt_tokens"] or 0
            ct = r["completion_tokens"] or 0
            agg["total_tokens"] += pt + ct

    # --- print + write markdown ---------------------------------------------
    out_md: list[str] = []
    out_md.append("# Coding round 1 — cross-model summary\n")
    out_md.append("## Per-model overview\n")
    out_md.append(
        "| Provider | Model | OK/Err/Miss | Σ codes | Σ latency (s) | Σ tokens |"
    )
    out_md.append("|---|---|---|---|---|---|")
    for (provider, model), agg in sorted(per_model.items()):
        out_md.append(
            f"| {provider} | `{model}` | "
            f"{agg['ok']}/{agg['error']}/{agg['missing']} | "
            f"{agg['total_codes']} | "
            f"{agg['total_latency_ms'] / 1000:.1f} | "
            f"{agg['total_tokens']} |"
        )
    out_md.append("")

    # Per-informant breakdown (compact form, codes per informant per model)
    out_md.append("## Codes per informant per model")
    out_md.append("")
    out_md.append("| Model | " + " | ".join(INFORMANTS) + " | Σ |")
    out_md.append("|---" + "|---" * (len(INFORMANTS) + 1) + "|")
    for (provider, model) in sorted(per_model):
        codes_per_inf: list[str] = []
        total = 0
        for informant in INFORMANTS:
            rec = next(
                (r for r in rows if r["model"] == model and r["informant"] == informant), None
            )
            if rec and rec["status"] == "ok":
                codes_per_inf.append(str(rec["n_codes"]))
                total += rec["n_codes"]
            elif rec and rec["status"] == "error":
                codes_per_inf.append("err")
            else:
                codes_per_inf.append("—")
        out_md.append(f"| `{model}` | " + " | ".join(codes_per_inf) + f" | **{total}** |")

    md_text = "\n".join(out_md) + "\n"
    print(md_text)

    (CODING_DIR / "summary_round1.md").write_text(md_text, encoding="utf-8")
    (CODING_DIR / "summary_round1.json").write_text(
        json.dumps({"rows": rows, "per_model": {f"{p}/{m}": a for (p, m), a in per_model.items()}},
                   ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

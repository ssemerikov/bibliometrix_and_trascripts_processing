#!/usr/bin/env python3
"""Cross-model agreement analysis over round-1 coding outputs.

Computes pairwise Jaccard agreement (quote-set and theme-set) between every
pair of models that coded the same informant, plus a code-consensus tally
(how many quotes were chosen by ≥k models per informant).

Inputs:
  data/coding/coding_round1_*.json (all round-1 outputs, any provider)

Outputs:
  data/coding/agreement_round1.json — full pairwise + consensus data
  data/coding/agreement_round1.md — human-readable summary

Used by round-2 axial coding as a guide to «universally salient» quotes,
and by chapter-3 benchmark to characterise inter-model agreement.
"""

from __future__ import annotations

import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.evaluator.auto_metrics import summarise  # noqa: E402

CODING_DIR = ROOT / "data" / "coding"

_FILE_RE = re.compile(r"^coding_round1_(?P<provider>[^_]+)_(?P<model>.+)\.json$")


def discover_models() -> dict[str, list[dict]]:
    """Return {model_name: [CodingResult-dicts]} from all round-1 files."""
    by_model: dict[str, list[dict]] = {}
    for p in sorted(CODING_DIR.glob("coding_round1_*.json")):
        if "_meta_" in p.name:
            continue
        m = _FILE_RE.match(p.name)
        if not m:
            continue
        try:
            data = json.loads(p.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            print(f"[warn] skipping malformed {p.name}: {exc}", file=sys.stderr)
            continue
        if not isinstance(data, list) or not data:
            continue
        # Keep only the smallest-meaningful tag (provider/model)
        tag = f"{m.group('provider')}/{m.group('model')}"
        by_model[tag] = data
    return by_model


def main() -> int:
    by_model = discover_models()
    if len(by_model) < 2:
        print(f"[error] need ≥2 model outputs; have {len(by_model)}", file=sys.stderr)
        return 1

    print(f"[info] {len(by_model)} models, {sum(len(v) for v in by_model.values())} coding results")

    summary = summarise(by_model)

    # --- aggregate per-informant averages ---------------------------------
    by_informant_quote: dict[str, list[float]] = defaultdict(list)
    by_informant_theme: dict[str, list[float]] = defaultdict(list)
    for p in summary.pairwise:
        by_informant_quote[p.informant_id].append(p.quote_jaccard)
        by_informant_theme[p.informant_id].append(p.theme_jaccard)

    # --- write JSON -------------------------------------------------------
    out_json = CODING_DIR / "agreement_round1.json"
    out_json.write_text(
        json.dumps(
            {
                "models": summary.models,
                "informants": summary.informants,
                "pairwise": [p.model_dump() for p in summary.pairwise],
                "quote_consensus_counts": summary.quote_consensus_counts,
                "per_informant_mean": {
                    informant_id: {
                        "quote_jaccard_mean": sum(scores) / len(scores) if scores else 0.0,
                        "theme_jaccard_mean": (
                            sum(by_informant_theme[informant_id])
                            / len(by_informant_theme[informant_id])
                        ),
                        "n_pairs": len(scores),
                    }
                    for informant_id, scores in by_informant_quote.items()
                },
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )

    # --- write markdown ---------------------------------------------------
    out_md_lines: list[str] = []
    out_md_lines.append("# Cross-model agreement (round 1)\n")
    out_md_lines.append(f"Models analysed: **{len(summary.models)}**\n")
    out_md_lines.append(f"Informants present: **{len(summary.informants)}**\n")
    out_md_lines.append(f"Pairwise observations: **{len(summary.pairwise)}**\n\n")

    out_md_lines.append("## Per-informant mean Jaccard agreement\n")
    out_md_lines.append("| Informant | quote-set Jaccard | theme-set Jaccard | n pairs |")
    out_md_lines.append("|---|---:|---:|---:|")
    for informant_id in sorted(by_informant_quote):
        q_scores = by_informant_quote[informant_id]
        t_scores = by_informant_theme[informant_id]
        qm = sum(q_scores) / len(q_scores) if q_scores else 0.0
        tm = sum(t_scores) / len(t_scores) if t_scores else 0.0
        out_md_lines.append(f"| {informant_id} | {qm:.3f} | {tm:.3f} | {len(q_scores)} |")
    out_md_lines.append("")

    out_md_lines.append("## Code consensus per informant\n")
    out_md_lines.append("How many distinct quotes were selected by at least k models.\n")
    out_md_lines.append("| Informant | k=1 | k=2 | k=3 | k≥4 |")
    out_md_lines.append("|---|---:|---:|---:|---:|")
    for informant_id in sorted(summary.quote_consensus_counts):
        counts = summary.quote_consensus_counts[informant_id]
        k1 = counts.get(1, 0)
        k2 = counts.get(2, 0)
        k3 = counts.get(3, 0)
        k4plus = max((v for k, v in counts.items() if k >= 4), default=0)
        out_md_lines.append(f"| {informant_id} | {k1} | {k2} | {k3} | {k4plus} |")
    out_md_lines.append("")

    out_md_lines.append("## Top model pairs by mean quote-Jaccard (across all informants)\n")
    pair_means: dict[tuple[str, str], list[float]] = defaultdict(list)
    for p in summary.pairwise:
        pair_means[(p.model_a, p.model_b)].append(p.quote_jaccard)
    pair_avg = sorted(
        ((sum(v) / len(v), a, b, len(v)) for (a, b), v in pair_means.items()),
        reverse=True,
    )
    out_md_lines.append("| Model A | Model B | mean quote-Jaccard | n informants |")
    out_md_lines.append("|---|---|---:|---:|")
    for mean, a, b, n in pair_avg[:15]:
        out_md_lines.append(f"| `{a}` | `{b}` | {mean:.3f} | {n} |")
    out_md_lines.append("")

    out_md = "\n".join(out_md_lines) + "\n"
    (CODING_DIR / "agreement_round1.md").write_text(out_md, encoding="utf-8")
    print(out_md)
    print(f"[done] wrote {out_json.name} + agreement_round1.md")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
